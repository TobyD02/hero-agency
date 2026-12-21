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

local Generator = {}

--- Takes an entry at random, filling the pool again from the list once it is used up
---@generic T
---@param pool T[]
---@param list T[]
---@param random RandomInteger
---@return T
local function draw(pool, list, random)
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

--- New heroes, who share no name or look while there are enough to go round
---@param count integer
---@param random RandomInteger
---@return Person[]
function Generator.generate(count, random)
	local firstNames, lastNames, looks = {}, {}, {}
	local people = {}
	for id = 1, count do
		people[id] = {
			id = id,
			firstName = draw(firstNames, names.first, random),
			lastName = draw(lastNames, names.last, random),
			look = draw(looks, config.looks, random),
			stats = rollStats(random),
		}
	end

	return people
end

return Generator
