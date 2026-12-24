--- Plays campaigns through the real campaign code with a simple player, and prints how they went.
--- From the root:
---
---   luajit scripts/simulate_campaign.lua [campaigns] [seed]
---
--- No mission is played: each is won by the chance in `scripts/mission_odds.lua`, which says how that
--- was measured. The player looks in every half hour, and:
---
--- - hires whoever is first for hire in a role the team lacks, up to `TEAM_WANTED`
--- - moves as soon as it can, and starts every upgrade it can pay for, keeping the next day's wages,
---   the quarters first while there is no room to hire and then the cheapest
--- - answers every call it has at least an even chance at, the best paid first, with the best suited
---   of those who are fit and have most of their health
---
--- A campaign ends when Hope runs out, `SKYSCRAPER_DAYS` after reaching the skyscraper, or after
--- `MOST_DAYS`.

package.path = "./?.lua;" .. package.path

local Campaign = require("game.campaign.campaign")
local calls = require("game.content.calls")
local Random = require("core.random")
local Roles = require("game.people.roles")
local SquadSuggestion = require("game.team.squad_suggestion")
local missionConfig = require("game.config.mission")
local odds = require("scripts.mission_odds")

local MINUTES_PER_DAY = 24 * 60
--- How long the player leaves between looks, in minutes
local LOOK_MINUTES = 30
--- A squad and two to stand in
local TEAM_WANTED = 6
--- The least chance of winning a call is answered at
local LEAST_CHANCE = 0.5
--- The least share of their health a hero is sent with
local LEAST_HEALTH = 0.8
local MOST_DAYS = 200
local SKYSCRAPER_DAYS = 10
--- A campaign alive with no mission won for this long is stuck
local STUCK_DAYS = 10
local SIZES = 5

---@class Tally What one campaign did in one building
---@field days number
---@field missions integer
---@field won integer
---@field arrived integer? Money on moving in
---@field missed integer Calls within its size that ran out
---@field open number Minutes there was a call on the map, had nobody answered any
---@field left { money: integer, team: integer, level: number, hope: integer, chaos: integer }? As
--- they were when it moved out, or when the campaign ended

---@class Played
---@field sizes table<integer, Tally>
---@field hopeLost boolean
---@field stuck boolean
---@field reached integer The biggest building got to
---@field hiredAfter integer? Missions before the first hire

---@param people Person[]
---@return number
local function averageLevel(people)
	local total = 0
	for _, person in ipairs(people) do
		total = total + person.level
	end

	return total / #people
end

--- Hires while there is room, money and a team smaller than wanted
---@param campaign Campaign
---@return boolean hired
local function hire(campaign)
	local roster = campaign:getRoster()
	local team = roster:getTeam()
	if #team >= TEAM_WANTED or not roster:hasRoom() or not roster:canAffordToHire() then
		return false
	end

	local held = {}
	for _, person in ipairs(team) do
		held[Roles.suggest(person.stats, person.abilities).id] = true
	end
	local candidates = roster:getCandidates()
	for _, person in ipairs(candidates) do
		if not held[Roles.suggest(person.stats, person.abilities).id] then
			return roster:hire(person.id)
		end
	end

	return candidates[1] ~= nil and roster:hire(candidates[1].id)
end

--- Whether a cost can be paid with a day's wages left over
---@param campaign Campaign
---@param cost integer
---@return boolean
local function spare(campaign, cost)
	return campaign:getStandings():getMoney() - cost >= campaign:getRoster():getWageBill()
end

--- Moves if it can, and starts every upgrade it can pay for, keeping the next day's wages. The
--- quarters go first while there is no room to hire, and then the cheapest.
---@param campaign Campaign
local function build(campaign)
	local headquarters = campaign:getHeadquarters()
	local move = headquarters:getNextMove()
	if move and spare(campaign, move.cost) then
		headquarters:move()
	end

	local roster = campaign:getRoster()
	local crowded = not roster:hasRoom() and #roster:getTeam() < TEAM_WANTED
	---@param id UpgradeId
	---@return number
	local function rank(id)
		local next = headquarters:getNext(id)
		if id == "quarters" and crowded then
			return 0
		end
		return next and next.cost or math.huge
	end
	local ids = { "radio", "infirmary", "training", "quarters" }
	table.sort(ids, function(a, b)
		return rank(a) < rank(b)
	end)
	for _, id in ipairs(ids) do
		local next = headquarters:getNext(id)
		if next and spare(campaign, next.cost) then
			headquarters:upgrade(id)
		end
	end
end

--- Who would be sent on a call now
---@param campaign Campaign
---@return Person[]
local function squadOf(campaign)
	local ready = {}
	for _, person in ipairs(campaign:getFitPeople()) do
		if campaign:getHealthShare(person) >= LEAST_HEALTH then
			table.insert(ready, person)
		end
	end

	local ids = SquadSuggestion.suggest(ready, missionConfig.squadSize, campaign:getLastSquad(), function(person)
		return campaign:getHealthShare(person)
	end)
	local chosen = {}
	for _, id in ipairs(ids) do
		for _, person in ipairs(ready) do
			if person.id == id then
				table.insert(chosen, person)
			end
		end
	end

	return chosen
end

--- The open call to answer, if there is one worth answering: the hardest, which pays the most, and
--- of those the likeliest won
---@param campaign Campaign
---@return Call? call
---@return Person[] squad
---@return MissionOdds? chances
local function choose(campaign)
	local squad = squadOf(campaign)
	if #squad == 0 then
		return nil, squad, nil
	end

	local level = math.floor(averageLevel(squad) + 0.5)
	local building = campaign:getHeadquarters():getBuilding()
	local best, bestChances
	for _, call in ipairs(campaign:getAgency():getCalls()) do
		local chances = odds(building, call.difficulty, #squad, level)
		if chances and chances.win >= LEAST_CHANCE then
			local harder = not best or call.difficulty > best.difficulty
			if harder or (call.difficulty == best.difficulty and chances.win > bestChances.win) then
				best, bestChances = call, chances
			end
		end
	end

	return best, squad, bestChances
end

--- How finely chances are told apart
local CHANCE_STEPS = 10000

---@param random Random
---@param chance number From 0 to 1
---@return boolean
local function happens(random, chance)
	return random:integer(1, CHANCE_STEPS) <= chance * CHANCE_STEPS
end

--- Settles a mission by its chances, and applies it as one played would be
---@param campaign Campaign
---@param call Call
---@param squad Person[]
---@param chances MissionOdds
---@param random Random
---@return boolean won
local function answer(campaign, call, squad, chances, random)
	local won = happens(random, chances.win)
	local side = won and chances.won or chances.lost
	local states = {}
	for index, person in ipairs(squad) do
		local down = happens(random, side.down)
		states[index] = { id = person.id, health = down and 0 or side.health }
	end
	campaign:setLastSquad(squad)
	campaign:finishMission(call, won, states, side.experience)

	return won
end

---@return Tally
local function newTally()
	return { days = 0, missions = 0, won = 0, missed = 0, open = 0 }
end

---@param campaign Campaign
---@param tally Tally
local function leave(campaign, tally)
	local standings, team = campaign:getStandings(), campaign:getRoster():getTeam()
	tally.left = {
		money = standings:getMoney(),
		team = #team,
		level = averageLevel(team),
		hope = standings:getHope(),
		chaos = standings:getChaos(),
	}
end

---@param seed integer
---@return Played
local function play(seed)
	local campaign = Campaign.new(seed)
	local random = Random.new(Random.derive(seed, 1))
	local agency, headquarters = campaign:getAgency(), campaign:getHeadquarters()
	local played = { sizes = { newTally() }, hopeLost = false, stuck = false, reached = 1 }
	local tally = played.sizes[1]
	local size, missions, skyscraperAt = 1, 0, nil
	local lastWonAt, shownUntil = 0, 0
	---@type table<integer, Call> The calls open at the last look
	local open = {}

	while agency:getTime() < MOST_DAYS * MINUTES_PER_DAY do
		local before = agency:getTime()
		agency:setSpeed(1)
		agency:update(LOOK_MINUTES)
		local now = agency:getTime()
		tally.days = tally.days + (now - before) / MINUTES_PER_DAY

		local stillOpen = {}
		for _, call in ipairs(agency:getCalls()) do
			stillOpen[call.id] = call
		end
		for id, call in pairs(open) do
			if not stillOpen[id] and not call.beyond then
				tally.missed = tally.missed + 1
			end
		end

		-- Time with a call on the map if none were answered: each counts from when it came in until
		-- it would have run out
		tally.open = tally.open + math.max(0, math.min(now, shownUntil) - before)
		for _, call in ipairs(agency:getCalls()) do
			shownUntil = math.max(shownUntil, call.expiresAt)
		end

		if campaign:getStandings():isHopeLost() then
			played.hopeLost = true
			break
		end

		if headquarters:getBuilding() > size then
			leave(campaign, tally)
			size = headquarters:getBuilding()
			tally = newTally()
			played.sizes[size], played.reached = tally, size
			tally.arrived = campaign:getStandings():getMoney()
			skyscraperAt = size == SIZES and now or nil
		end

		while hire(campaign) do
			played.hiredAfter = played.hiredAfter or missions
		end
		build(campaign)

		local call, squad, chances = choose(campaign)
		while call and chances do
			missions = missions + 1
			tally.missions = tally.missions + 1
			if answer(campaign, call, squad, chances, random) then
				tally.won = tally.won + 1
				lastWonAt = now
			end
			if campaign:getStandings():isHopeLost() then
				break
			end
			call, squad, chances = choose(campaign)
		end

		open = {}
		for _, stillThere in ipairs(agency:getCalls()) do
			open[stillThere.id] = stillThere
		end

		if now - lastWonAt > STUCK_DAYS * MINUTES_PER_DAY then
			played.stuck = true
			break
		end
		if skyscraperAt and now - skyscraperAt >= SKYSCRAPER_DAYS * MINUTES_PER_DAY then
			break
		end
	end

	leave(campaign, tally)
	return played
end

--- The average of a number over the campaigns that have it
---@param list table[]
---@param read fun(item: table): number?
---@return number
local function mean(list, read)
	local total, count = 0, 0
	for _, item in ipairs(list) do
		local value = read(item)
		if value then
			total, count = total + value, count + 1
		end
	end

	return count > 0 and total / count or 0
end

---@param results Played[]
local function report(results)
	print("size reached  days missions  won% arrive  money team level hope chaos missed call%")
	for size = 1, SIZES do
		local tallies, moved = {}, {}
		for _, played in ipairs(results) do
			local tally = played.sizes[size]
			if tally then
				table.insert(tallies, tally)
				if size < played.reached then
					table.insert(moved, tally)
				end
			end
		end
		-- The time and missions a building takes are of those who got out of it
		local through = #moved > 0 and moved or tallies
		print(string.format("%4d %6.0f%% %5.1f %8.1f %4.0f%% %6.0f %6.0f %4.1f %5.1f %4.0f %5.0f %6.1f %4.0f%%", size,
			100 * #tallies / #results,
			mean(through, function(tally) return tally.days end),
			mean(through, function(tally) return tally.missions end),
			100 * mean(tallies, function(tally) return tally.missions > 0 and tally.won / tally.missions or nil end),
			mean(tallies, function(tally) return tally.arrived end),
			mean(tallies, function(tally) return tally.left.money end),
			mean(tallies, function(tally) return tally.left.team end),
			mean(tallies, function(tally) return tally.left.level end),
			mean(tallies, function(tally) return tally.left.hope end),
			mean(tallies, function(tally) return tally.left.chaos end),
			mean(tallies, function(tally) return tally.missed end),
			100 * mean(tallies, function(tally)
				return tally.days > 0 and tally.open / (tally.days * MINUTES_PER_DAY) or nil
			end)))
	end

	local function share(test)
		local count = 0
		for _, played in ipairs(results) do
			count = count + (test(played) and 1 or 0)
		end
		return 100 * count / #results
	end
	print(string.format("first hire after %.1f missions (%.0f%% within 5)",
		mean(results, function(played) return played.hiredAfter end),
		share(function(played) return played.hiredAfter ~= nil and played.hiredAfter <= 5 end)))
	print(string.format("Hope lost %.0f%%, stuck %.0f%%", share(function(played) return played.hopeLost end),
		share(function(played) return played.stuck end)))
end

assert(next(calls), "there are no calls")
local count, first = tonumber(arg[1]) or 200, tonumber(arg[2]) or 1
local results = {}
for seed = first, first + count - 1 do
	table.insert(results, play(seed --[[@as integer]]))
end
report(results)
