--- Plays many incidents, or whole missions, with every hero left on Auto and counts those won. From
--- the root:
---
---   luajit scripts/simulate_incidents.lua size difficulty heroes level [type] [seed] [count] [seconds]
---
--- The size is the agency's, the type is combat (the default), rescue, boss or mission, and those
--- played are of `count` seeds from `seed`, stopping early once `seconds` have gone by. Heroes are
--- those a new campaign starts with and then those first for hire, at full health, and each level
--- above 1 spends its points and takes offers as the game advises for their role. It prints the share won, then that share by
--- each hero's role and ability, which with more than one hero counts an incident once for each.
---
--- A mission is that of a call of the difficulty, with health and Focus carried between its
--- incidents. The route goes to a supply stop whenever one is next, and otherwise to any at random.
--- In place of the roles and abilities it prints one line of sums, which the table in
--- `scripts/simulate_campaign.lua` is made of:
---
---   mission size difficulty heroes level played won experienceWon experienceLost downWon downLost
---   healthWon healthLost
---
--- The experience is what the squad shares, `down` counts heroes down at the end, and `health` adds
--- up the share each of the others has left.

package.path = "./?.lua;" .. package.path

local Advice = require("game.people.advice")
local Campaign = require("game.campaign.campaign")
local calls = require("game.content.calls")
local Generator = require("game.incident.generator")
local Growth = require("game.people.growth")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local MissionPlan = require("game.mission_map.mission_plan")
local Profile = require("game.people.profile")
local Random = require("core.random")
local Scorer = require("game.scorer")
local roomSet = require("game.incident.room_set")
local Squad = require("game.squad")
local statList = require("game.people.stats")

--- Seconds of an incident's time in each update
local STEP = 0.05
--- An incident still undecided after this many seconds counts as not won
local LONGEST = 600

--- Takes someone up to a level, spending their points and taking offers as a simple player would:
--- on the stats and kinds of ability the game advises for their role
---@param person Person
---@param level integer
---@param random RandomInteger
local function raise(person, level, random)
	Growth.raise(person, level, random)
	while person.unspentPoints > 0 do
		local wanted, names = Advice.stats(person), {}
		for _, stat in ipairs(statList) do
			if wanted[stat.name] then
				table.insert(names, stat.name)
			end
		end
		Growth.spend(person, names[random(1, #names)])
	end
	while person.offers[1] do
		local choice = person.offers[1][1]
		for _, id in ipairs(person.offers[1]) do
			if Advice.suits(person, id) then
				choice = id
				break
			end
		end
		if not Growth.take(person, choice) then
			Growth.decline(person)
		end
	end
end

--- A new campaign's heroes, followed by those hired first
---@param count integer
---@param seed integer
---@return Person[]
local function heroesOf(count, seed)
	local campaign = Campaign.new(Random.derive(seed, 1))
	local people = campaign:getPlayerPeople()
	for _, candidate in ipairs(campaign:getRoster():getCandidates()) do
		table.insert(people, candidate)
	end
	assert(count <= #people, "a campaign does not have that many people")

	local heroes = {}
	for index = 1, count do
		heroes[index] = people[index]
	end

	return heroes
end

---@class Simulated
---@field won boolean
---@field undecided boolean
---@field profiles Profile[]

--- The heroes of a seed at a level, ready for a mission
---@param count integer How many
---@param level integer
---@param seed integer
---@return Profile[]
local function profilesOf(count, level, seed)
	math.randomseed(seed)
	local random = Random.new(seed):asFunction()

	local profiles = {}
	for index, person in ipairs(heroesOf(count, seed)) do
		raise(person, level, random)
		profiles[index] = Profile.derive(person)
	end

	return profiles
end

--- One incident played until it is decided, or for too long
---@param squad Squad Left with the health and Focus they end it with
---@param stopType MissionStopType
---@param size MissionSize
---@param random RandomInteger
---@return Incident
local function playIncident(squad, stopType, size, random)
	local generated = Generator.generate(stopType, roomSet, size, random)
	local layout = Layout.new(generated.rows, generated.cells)
	local incident = Incident.new(layout, squad, stopType, generated.rescueTime, nil, random)

	local passed = 0
	while not incident:getOutcome() and passed < LONGEST do
		incident:update(STEP)
		incident:takeCombatEvents()
		passed = passed + STEP
	end
	incident:storeHeroes()

	return incident
end

---@param agencySize integer
---@param difficulty integer
---@param count integer How many heroes
---@param level integer
---@param stopType MissionStopType
---@param seed integer
---@return Simulated
local function play(agencySize, difficulty, count, level, stopType, seed)
	local profiles = profilesOf(count, level, seed)
	local random = Random.new(seed):asFunction()

	local call = { id = 1, kind = "mugging", difficulty = difficulty, seed = seed }
	local size = MissionPlan.new(call --[[@as Call]], Random.new(seed):asFunction(), agencySize).size
	local outcome = playIncident(Squad.new(profiles), stopType, size, random):getOutcome()

	return { won = outcome == "won", undecided = outcome == nil, profiles = profiles }
end

--- A kind of call of a difficulty, by the seed
---@param difficulty integer
---@param seed integer
---@return string
local function kindOf(difficulty, seed)
	local ids = {}
	for id, definition in pairs(calls) do
		if definition.difficulty == difficulty then
			table.insert(ids, id)
		end
	end
	table.sort(ids)

	return ids[seed % #ids + 1]
end

--- The next stop a simple player takes: a supply stop if there is one, or else any
---@param map MissionMap
---@param random RandomInteger
---@return MissionStop
local function nextStop(map, random)
	local connections = map:getCurrentStop().connections
	for _, id in ipairs(connections) do
		if map:getStop(id).type == "supply" then
			return map:getStop(id)
		end
	end

	return map:getStop(connections[random(1, #connections)])
end

--- A call's whole mission, ended as `game/mission_flow.lua` ends one
---@param agencySize integer
---@param difficulty integer
---@param count integer How many heroes
---@param level integer
---@param seed integer
---@return boolean won
---@return integer experience
---@return HeroState[] states
local function playMission(agencySize, difficulty, count, level, seed)
	local squad = Squad.new(profilesOf(count, level, seed))
	local call = { id = 1, kind = kindOf(difficulty, seed), difficulty = difficulty, seed = seed }
	local plan = MissionPlan.new(call --[[@as Call]], Random.new(seed):asFunction(), agencySize)
	local map = plan.map
	local route = Random.new(Random.derive(seed, 2)):asFunction()
	local scorer = Scorer.new()

	while true do
		local stop = nextStop(map, route)
		map:moveTo(stop.id)
		if stop.type == "supply" then
			squad:resupply()
		else
			local random = Random.new(Random.derive(seed, stop.id)):asFunction()
			local incident = playIncident(squad, stop.type, plan.size, random)
			scorer:record(incident:getEvents())

			local down = squad:isDown()
			if down or #stop.connections == 0 then
				local won = not down and (#map:getFloors() > 2 or incident:getOutcome() == "won")
				return won, scorer:getExperience(won), squad:getStates()
			end
		end
	end
end

---@param tallies table<string, integer[]> Won and played, by name
---@param name string
---@param won boolean
local function tally(tallies, name, won)
	local found = tallies[name] or { 0, 0 }
	tallies[name] = found
	found[1], found[2] = found[1] + (won and 1 or 0), found[2] + 1
end

---@param title string
---@param tallies table<string, integer[]>
local function report(title, tallies)
	local names = {}
	for name in pairs(tallies) do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in ipairs(names) do
		local won, played = tallies[name][1], tallies[name][2]
		print(string.format("%s %s: %d/%d (%.0f%%)", title, name, won, played, 100 * won / played))
	end
end

local agencySize, difficulty = tonumber(arg[1]), tonumber(arg[2])
local count, level = tonumber(arg[3]), tonumber(arg[4])
local usage = "usage: size difficulty heroes level [type] [seed] [count] [seconds]"
assert(agencySize and difficulty and count and level, usage)
local stopType = arg[5] or "combat" --[[@as MissionStopType]]
local first, seeds = tonumber(arg[6]) or 1, tonumber(arg[7]) or 200
local seconds = tonumber(arg[8]) or math.huge

if arg[5] == "mission" then
	local started = os.time()
	local played, wins = 0, 0
	local experience, down, health = { 0, 0 }, { 0, 0 }, { 0, 0 }
	for seed = first, first + seeds - 1 do
		local won, gained, states = playMission(
			agencySize --[[@as integer]],
			difficulty --[[@as integer]],
			count --[[@as integer]],
			level --[[@as integer]],
			seed --[[@as integer]]
		)
		local side = won and 1 or 2
		played, wins = played + 1, wins + (won and 1 or 0)
		experience[side] = experience[side] + gained
		for _, state in ipairs(states) do
			if state.health <= 0 then
				down[side] = down[side] + 1
			else
				health[side] = health[side] + state.health
			end
		end
		if os.time() - started >= seconds then
			break
		end
	end
	print(string.format("mission %d %d %d %d %d %d %d %d %d %d %.2f %.2f", agencySize, difficulty, count, level,
		played, wins, experience[1], experience[2], down[1], down[2], health[1], health[2]))
	return
end

local all, roles, abilities, undecided = {}, {}, {}, 0
for seed = first, first + seeds - 1 do
	local result = play(
		agencySize --[[@as integer]],
		difficulty --[[@as integer]],
		count --[[@as integer]],
		level --[[@as integer]],
		stopType,
		seed --[[@as integer]]
	)
	tally(all, stopType, result.won)
	undecided = undecided + (result.undecided and 1 or 0)
	for _, profile in ipairs(result.profiles) do
		tally(roles, profile.role, result.won)
		for _, id in ipairs(profile.person.abilities) do
			tally(abilities, id, result.won)
		end
	end
end

report("won", all)
print("undecided: " .. undecided)
report("role", roles)
report("ability", abilities)
