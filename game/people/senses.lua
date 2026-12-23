local config = require("game.config.people")

--- How well someone's stats let them hide and notice who is hiding
local Senses = {}

---@param stats Stats
---@param shares table<StatName, number>
---@return number
local function weigh(stats, shares)
	local total = 0
	for name, share in pairs(shares) do
		total = total + stats[name] * share
	end

	return total
end

---@param stats Stats
---@return number stealth Mostly Dexterity
function Senses.stealth(stats)
	return weigh(stats, config.stealthStats)
end

---@param stats Stats
---@return number perception Wisdom
function Senses.perception(stats)
	return weigh(stats, config.perceptionStats)
end

return Senses
