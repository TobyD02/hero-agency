local class = require("core.class")

---@class TauntEntry
---@field by Unit
---@field left number Seconds

--- Who has taunted whom, and for how much longer
---@class Taunts
---@field _entries table<Unit, TauntEntry>
local Taunts = class()

---@return Taunts
function Taunts.new()
	return setmetatable({ _entries = {} }, Taunts) --[[@as Taunts]]
end

---@param self Taunts
---@param target Unit
---@param by Unit
---@param seconds number
function Taunts:apply(target, by, seconds)
	self._entries[target] = { by = by, left = seconds }
end

--- Who a unit has to go for. A taunt is over once its time is up or whoever made it is down.
---@param self Taunts
---@param unit Unit
---@return Unit? by
function Taunts:getTaunter(unit)
	local entry = self._entries[unit]
	if entry and entry.by:isAlive() then
		return entry.by
	end
end

--- Ends the taunt a unit is under, if any
---@param self Taunts
---@param unit Unit
function Taunts:remove(unit)
	self._entries[unit] = nil
end

---@param self Taunts
---@param dt number
function Taunts:update(dt)
	for unit, entry in pairs(self._entries) do
		entry.left = entry.left - dt
		if entry.left <= 0 or not entry.by:isAlive() then
			self._entries[unit] = nil
		end
	end
end

return Taunts
