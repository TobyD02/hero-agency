local class = require("core.class")

--- A character's Stamina or Focus in an incident: abilities spend it, and it may come back
---@class ResourcePool
---@field _most number
---@field _recovery number Each second, which is 0 for one that does not come back
---@field _current number
local ResourcePool = class()

---@param most number
---@param recovery number Each second
---@return ResourcePool Full
function ResourcePool.new(most, recovery)
	return setmetatable({ _most = most, _recovery = recovery, _current = most }, ResourcePool) --[[@as ResourcePool]]
end

---@param self ResourcePool
---@return number
function ResourcePool:get()
	return self._current
end

--- For one that does not start full
---@param self ResourcePool
---@param amount number
function ResourcePool:set(amount)
	self._current = math.max(0, math.min(self._most, amount))
end

---@param self ResourcePool
---@return number
function ResourcePool:getMost()
	return self._most
end

---@param self ResourcePool
---@param cost number
---@return boolean
function ResourcePool:has(cost)
	return self._current >= cost
end

--- Takes the cost, if there is that much
---@param self ResourcePool
---@param cost number
---@return boolean spent
function ResourcePool:spend(cost)
	if not self:has(cost) then
		return false
	end

	self._current = self._current - cost
	return true
end

---@param self ResourcePool
---@param dt number
function ResourcePool:recover(dt)
	self._current = math.min(self._most, self._current + self._recovery * dt)
end

return ResourcePool
