local config = require("game.config.people")

--- What anyone's stats give them to spend on abilities
local Resources = {}

---@param values Stats
---@param names StatName[]
---@return number
local function averageOf(values, names)
	local total = 0
	for _, name in ipairs(names) do
		total = total + values[name]
	end
	return total / #names
end

--- Stamina grows with the physical stats and Focus with the mental ones
---@param values Stats
---@return number stamina The most Stamina held
---@return number recovery Stamina that comes back each second
---@return number focus The most Focus held
function Resources.derive(values)
	local physical = averageOf(values, config.staminaStats)
	local mental = averageOf(values, config.focusStats)

	return physical * config.staminaPerAverageStat,
		physical * config.staminaRecoveryPerAverageStat,
		mental * config.focusPerAverageStat
end

return Resources
