local config = require("game.config.people")
local stats = require("game.people.stats")

--- What anyone's stats give them to spend on abilities
local Focus = {}

--- Both grow with the average of all the stats, so raising any one of them helps
---@param values Stats
---@return number most The most Focus held
---@return number recovery Focus that comes back each second
function Focus.derive(values)
	local total = 0
	for _, stat in ipairs(stats) do
		total = total + values[stat.name]
	end
	local average = total / #stats

	return average * config.focusPerAverageStat, average * config.focusRecoveryPerAverageStat
end

return Focus
