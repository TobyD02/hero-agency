local class = require("core.class")

---@class BoostEntry
---@field stat StatName
---@field points number
---@field left number Seconds

--- Who has which buffs, and for how much longer. Different buffs add up, and the same one does not
--- stack. Each change is passed on to the unit's attributes.
---@class Boosts
---@field _entries table<Unit, table<AbilityId, BoostEntry>>
local Boosts = class()

---@return Boosts
function Boosts.new()
	return setmetatable({ _entries = {} }, Boosts) --[[@as Boosts]]
end

---@param unit Unit
---@param entries table<AbilityId, BoostEntry>
local function refresh(unit, entries)
	local bonus = {}
	for _, entry in pairs(entries) do
		bonus[entry.stat] = (bonus[entry.stat] or 0) + entry.points
	end
	unit:getAttributes():setBonus(bonus)
end

---@param self Boosts
---@param unit Unit
---@param id AbilityId
---@return boolean
function Boosts:has(unit, id)
	return self._entries[unit] ~= nil and self._entries[unit][id] ~= nil
end

--- Gives a unit a buff, in place of the same one if it has it
---@param self Boosts
---@param unit Unit
---@param ability CharacterAbility A buff
function Boosts:apply(unit, ability)
	local entries = self._entries[unit] or {}
	self._entries[unit] = entries
	entries[ability.id] = { stat = ability.boost, points = ability.strength, left = ability.duration }
	refresh(unit, entries)
end

--- Buffs wear off with time, and are lost by going down
---@param self Boosts
---@param dt number
function Boosts:update(dt)
	for unit, entries in pairs(self._entries) do
		local ended = false
		for id, entry in pairs(entries) do
			entry.left = entry.left - dt
			if entry.left <= 0 or not unit:isAlive() then
				entries[id] = nil
				ended = true
			end
		end
		if ended then
			refresh(unit, entries)
		end
	end
end

return Boosts
