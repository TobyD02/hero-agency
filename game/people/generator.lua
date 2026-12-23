local config = require("game.config.people")
local names = require("game.content.names")
local statList = require("game.people.stats")

--- Who someone is. Plain data: what they can do is derived from it.
---@class Person
---@field id integer
---@field firstName string
---@field lastName string
---@field look integer Sprite number
---@field stats Stats
---@field abilities AbilityId[]
---@field level integer
---@field experience integer Gained towards the next level
---@field unspentPoints integer Stat points from levels, not yet put into a stat
---@field offers AbilityId[][] Abilities to choose from, one offer for each not yet answered
---@field organisationId integer? The organisation they belong to, if any
---@field setup UnitSetup? How the player last had them set up in an incident
---@field condition Condition? How worn they were after their last mission. Full without one.
---@field injuredUntil number? In the agency's minutes. They are fit once it has passed.

local Generator = {}

--- Takes an entry at random, filling the pool again from the list once it is used up
---@generic T
---@param pool T[]
---@param list T[]
---@param random RandomInteger
---@return T
function Generator.draw(pool, list, random)
	if #pool == 0 then
		for index, entry in ipairs(list) do
			pool[index] = entry
		end
	end

	return table.remove(pool, random(1, #pool))
end

---@param random RandomInteger
---@return Stats
local function rollStats(random)
	local stats = {}
	for _, stat in ipairs(statList) do
		stats[stat.name] = config.startingStat
	end
	for _ = 1, config.sparePoints do
		local name = statList[random(1, #statList)].name
		stats[name] = stats[name] + 1
	end

	return stats
end

--- The basic abilities and then the others, none twice
---@param random RandomInteger
---@return AbilityId[]
local function rollAbilities(random)
	local abilities = {}
	for _, id in ipairs(config.basicAbilities) do
		table.insert(abilities, id)
	end

	local pool = {}
	for _ = 1, random(config.fewestExtraAbilities, config.mostExtraAbilities) do
		table.insert(abilities, Generator.draw(pool, config.abilityChoices, random))
	end

	return abilities
end

--- How many surnames are tried before someone shares a full name
local NAME_TRIES = 20

--- New heroes, who share no name or look while there are enough to go round
---@param count integer
---@param random RandomInteger
---@param taken table<string, boolean>? Full names others have, which are avoided
---@return Person[]
function Generator.generate(count, random, taken)
	local firstNames, lastNames, looks = {}, {}, {}
	local people = {}
	for id = 1, count do
		local firstName = Generator.draw(firstNames, names.first, random)
		local lastName = Generator.draw(lastNames, names.last, random)
		for _ = 1, NAME_TRIES do
			if not (taken and taken[firstName .. " " .. lastName]) then
				break
			end
			lastName = Generator.draw(lastNames, names.last, random)
		end

		people[id] = {
			id = id,
			firstName = firstName,
			lastName = lastName,
			look = Generator.draw(looks, config.looks, random),
			stats = rollStats(random),
			abilities = rollAbilities(random),
			level = 1,
			experience = 0,
			unspentPoints = 0,
			offers = {},
		}
	end

	return people
end

return Generator
