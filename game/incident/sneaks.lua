local class = require("core.class")

--- Who is sneaking, and for how much longer. Each change is passed on to the unit's attributes.
---@class Sneaks
---@field _left table<Unit, number> Seconds
local Sneaks = class()

---@return Sneaks
function Sneaks.new()
	return setmetatable({ _left = {} }, Sneaks) --[[@as Sneaks]]
end

--- Starts a unit sneaking
---@param self Sneaks
---@param unit Unit
---@param ability CharacterAbility A sneak one
function Sneaks:apply(unit, ability)
	self._left[unit] = ability.duration
	unit:getAttributes():setSneak(ability.strength)
end

--- Sneaking wears off with time, and is lost by going down
---@param self Sneaks
---@param dt number
function Sneaks:update(dt)
	for unit, left in pairs(self._left) do
		left = left - dt
		if left <= 0 or not unit:isAlive() then
			self._left[unit] = nil
			unit:getAttributes():setSneak(nil)
		else
			self._left[unit] = left
		end
	end
end

return Sneaks
