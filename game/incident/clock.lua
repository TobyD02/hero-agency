local class = require("core.class")
local config = require("game.config.incident")
local Log = require("core.log")

--- How fast time passes: pause and slow motion
---@class Clock
---@field _paused boolean
---@field _slowed boolean
---@field _held boolean Whether it was paused by hold, to be undone by release
local Clock = class()

---@return Clock
function Clock.new()
	return setmetatable({ _paused = false, _slowed = false, _held = false }, Clock) --[[@as Clock]]
end

---@param self Clock
function Clock:togglePause()
	self._paused = not self._paused
	self._held = false
	Log.debug("Pause", { on = self._paused })
end

--- Pauses, to be undone by release. What is paused already is left as it is.
---@param self Clock
function Clock:hold()
	if not self._paused then
		self:togglePause()
		self._held = true
	end
end

--- Undoes hold, unless pause has been changed since
---@param self Clock
function Clock:release()
	if self._held then
		self:togglePause()
	end
end

---@param self Clock
function Clock:toggleSlow()
	self._slowed = not self._slowed
	Log.debug("Slow motion", { on = self._slowed })
end

---@param self Clock
---@return boolean
function Clock:isPaused()
	return self._paused
end

---@param self Clock
---@return boolean
function Clock:isSlowed()
	return self._slowed
end

--- How fast time passes compared with real time. Everything in an incident goes by this.
---@param self Clock
---@return number
function Clock:getTimeScale()
	if self._paused then
		return 0
	end

	return self._slowed and config.slowTimeScale or 1
end

return Clock
