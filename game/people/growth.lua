local config = require("game.config.growth")

--- How a person gains experience and levels, and spends the points they give
local Growth = {}

--- The experience it takes to reach the next level from this one
---@param level integer
---@return integer
function Growth.needed(level)
	return config.experiencePerLevel * level
end

--- Gives a person experience, taking them up as many levels as it covers. At the last level there is
--- nothing more to gain.
---@param person Person
---@param experience integer
---@return integer levels How many they went up
function Growth.gain(person, experience)
	local levels = 0
	person.experience = person.experience + experience
	while person.level < config.mostLevel and person.experience >= Growth.needed(person.level) do
		person.experience = person.experience - Growth.needed(person.level)
		person.level = person.level + 1
		person.unspentPoints = person.unspentPoints + config.pointsPerLevel
		levels = levels + 1
	end
	if person.level >= config.mostLevel then
		person.experience = 0
	end

	return levels
end

--- Puts one unspent point into a stat
---@param person Person
---@param stat StatName
---@return boolean spent
function Growth.spend(person, stat)
	if person.unspentPoints < 1 then
		return false
	end

	person.unspentPoints = person.unspentPoints - 1
	person.stats[stat] = person.stats[stat] + 1
	return true
end

return Growth
