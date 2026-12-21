local class = require("core.class")
local config = require("game.config.incident")

--- The first aid a downed unit has had towards getting up
---@class FirstAid
---@field _seconds number
local FirstAid = class()

---@return FirstAid
function FirstAid.new()
	return setmetatable({ _seconds = 0 }, FirstAid) --[[@as FirstAid]]
end

--- Adds to it. Once there has been enough it starts again from nothing.
---@param self FirstAid
---@param seconds number
---@return boolean enough
function FirstAid:tend(seconds)
	self._seconds = self._seconds + seconds
	if self._seconds < config.reviveTime then
		return false
	end

	self._seconds = 0
	return true
end

--- From 0 to 1
---@param self FirstAid
---@return number
function FirstAid:getProgress()
	return self._seconds / config.reviveTime
end

return FirstAid
