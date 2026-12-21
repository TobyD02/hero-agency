local class = require("core.class")

--- Time passing at a chosen speed, in whole or part minutes of the game's own time
---@class SimClock
---@field _time number
---@field _minutesPerSecond number At a speed of 1
---@field _speed number 0 is paused
local SimClock = class()

---@param time number Minutes so far
---@param minutesPerSecond number How many minutes go by in a real second at a speed of 1
---@return SimClock
function SimClock.new(time, minutesPerSecond)
	local self = setmetatable({ _time = time, _minutesPerSecond = minutesPerSecond, _speed = 0 }, SimClock)
	return self --[[@as SimClock]]
end

---@param self SimClock
---@return number minutes
function SimClock:getTime()
	return self._time
end

--- A new clock starts paused
---@param self SimClock
---@param speed number A multiple of the normal rate, or 0 to pause
function SimClock:setSpeed(speed)
	self._speed = math.max(0, speed)
end

---@param self SimClock
---@return number
function SimClock:getSpeed()
	return self._speed
end

---@param self SimClock
---@return boolean
function SimClock:isPaused()
	return self._speed == 0
end

--- How many game minutes a stretch of real time is worth at the current speed
---@param self SimClock
---@param dt number Seconds
---@return number minutes
function SimClock:minutesIn(dt)
	return dt * self._speed * self._minutesPerSecond
end

---@param self SimClock
---@param minutes number
function SimClock:advance(minutes)
	self._time = self._time + minutes
end

return SimClock
