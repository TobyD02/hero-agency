--- Plays many incidents with every hero left on Auto and counts those won. From the root:
---
---   luajit scripts/simulate_incidents.lua size difficulty heroes level [type] [seed] [count]
---
--- The size is the agency's, the type is combat (the default), rescue or boss, and the incidents
--- are those of `count` seeds from `seed`. Heroes are those a new campaign starts with and then those
--- first for hire, at full health, and each level above 1 spends its points and takes offers at
--- random. One incident is played, not a whole mission. It prints the share won, then that share by each hero's role and
--- ability, which with more than one hero counts an incident once for each.

package.path = "./?.lua;" .. package.path

local Campaign = require("game.campaign.campaign")
local Generator = require("game.incident.generator")
local Growth = require("game.people.growth")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local MissionPlan = require("game.mission_map.mission_plan")
local Profile = require("game.people.profile")
local Random = require("core.random")
local roomSet = require("game.incident.room_set")
local Squad = require("game.squad")
local statList = require("game.people.stats")

--- Seconds of an incident's time in each update
local STEP = 0.05
--- An incident still undecided after this many seconds counts as not won
local LONGEST = 600

---@param person Person
---@param level integer
---@param random RandomInteger
local function raise(person, level, random)
	Growth.raise(person, level, random)
	while Growth.spend(person, statList[random(1, #statList)].name) do
	end
	while person.offers[1] do
		if not Growth.take(person, person.offers[1][1]) then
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

---@param agencySize integer
---@param difficulty integer
---@param count integer How many heroes
---@param level integer
---@param stopType MissionStopType
---@param seed integer
---@return Simulated
local function play(agencySize, difficulty, count, level, stopType, seed)
	math.randomseed(seed)
	local random = Random.new(seed):asFunction()

	local profiles = {}
	for index, person in ipairs(heroesOf(count, seed)) do
		raise(person, level, random)
		profiles[index] = Profile.derive(person)
	end

	local call = { id = 1, kind = "mugging", difficulty = difficulty, seed = seed }
	local size = MissionPlan.new(call --[[@as Call]], Random.new(seed):asFunction(), agencySize).size
	local generated = Generator.generate(stopType, roomSet, size, random)
	local layout = Layout.new(generated.rows, generated.cells)
	local incident = Incident.new(layout, Squad.new(profiles), stopType, generated.rescueTime, nil, random)

	local passed = 0
	while not incident:getOutcome() and passed < LONGEST do
		incident:update(STEP)
		incident:takeCombatEvents()
		passed = passed + STEP
	end

	local outcome = incident:getOutcome()
	return { won = outcome == "won", undecided = outcome == nil, profiles = profiles }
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
assert(agencySize and difficulty and count and level, "usage: size difficulty heroes level [type] [seed] [count]")
local stopType = arg[5] or "combat" --[[@as MissionStopType]]
local first, seeds = tonumber(arg[6]) or 1, tonumber(arg[7]) or 200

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
