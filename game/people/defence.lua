local config = require("game.config.people")

--- How hard someone's stats make them to hit
local Defence = {}

--- Defence is the better of Dexterity (evasion) and the average of Strength and Constitution
--- (toughness)
---@param stats Stats
---@return number chance From 0 to 1 that a hit misses
function Defence.avoidChance(stats)
	local defence = math.max(stats.dexterity, (stats.strength + stats.constitution) / 2)
	return math.min(config.mostAvoid, defence * config.avoidPerDefence)
end

return Defence
