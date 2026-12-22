local class = require("core.class")
local FirstAid = require("game.incident.first_aid")

--- A unit's health, and the first aid that gets it back up once there is none
---@class Vitals
---@field _most number
---@field _health number None left means down
---@field _firstAid FirstAid Had while down
local Vitals = class()

---@param most number
---@param health number
---@return Vitals
function Vitals.new(most, health)
	return setmetatable({ _most = most, _health = health, _firstAid = FirstAid.new() }, Vitals) --[[@as Vitals]]
end

---@param self Vitals
---@return number
function Vitals:get()
	return self._health
end

---@param self Vitals
---@return number
function Vitals:getMost()
	return self._most
end

---@param self Vitals
---@return boolean
function Vitals:isUp()
	return self._health > 0
end

---@param self Vitals
---@param amount number
function Vitals:damage(amount)
	self._health = math.max(0, self._health - amount)
end

--- Restores health, up to the most. Nothing for someone who is down.
---@param self Vitals
---@param amount number
---@return number restored
function Vitals:heal(amount)
	if not self:isUp() then
		return 0
	end

	local before = self._health
	self._health = math.min(self._most, before + amount)
	return self._health - before
end

--- Gives first aid to someone who is down, who gets up on 1 health once they have had enough
---@param self Vitals
---@param seconds number
---@return boolean revived
function Vitals:tend(seconds)
	if self:isUp() or not self._firstAid:tend(seconds) then
		return false
	end

	self._health = 1
	return true
end

--- How far first aid has got, from 0 to 1
---@param self Vitals
---@return number
function Vitals:getReviveProgress()
	return self._firstAid:getProgress()
end

return Vitals
