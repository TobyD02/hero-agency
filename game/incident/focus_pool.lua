local class = require("core.class")

--- A character's Focus in an incident: it starts full, abilities spend it and it comes back
---@class FocusPool
---@field _most number
---@field _recovery number Each second
---@field _current number
local FocusPool = class()

---@param most number
---@param recovery number Each second
---@return FocusPool
function FocusPool.new(most, recovery)
	return setmetatable({ _most = most, _recovery = recovery, _current = most }, FocusPool) --[[@as FocusPool]]
end

---@param self FocusPool
---@return number
function FocusPool:get()
	return self._current
end

---@param self FocusPool
---@return number
function FocusPool:getMost()
	return self._most
end

---@param self FocusPool
---@param cost number
---@return boolean
function FocusPool:has(cost)
	return self._current >= cost
end

--- Takes the cost, if there is that much
---@param self FocusPool
---@param cost number
---@return boolean spent
function FocusPool:spend(cost)
	if not self:has(cost) then
		return false
	end

	self._current = self._current - cost
	return true
end

---@param self FocusPool
---@param dt number
function FocusPool:recover(dt)
	self._current = math.min(self._most, self._current + self._recovery * dt)
end

return FocusPool
