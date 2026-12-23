local class = require("core.class")
local config = require("game.config.incident")

--- The first aid a downed unit has had towards getting up
---@class FirstAid
---@field _uses integer
local FirstAid = class()

---@return FirstAid
function FirstAid.new()
	return setmetatable({ _uses = 0 }, FirstAid) --[[@as FirstAid]]
end

--- Adds one use. Once there have been enough it starts again from nothing.
---@param self FirstAid
---@return boolean enough
function FirstAid:tend()
	self._uses = self._uses + 1
	if self._uses < config.reviveUses then
		return false
	end

	self._uses = 0
	return true
end

--- From 0 to 1
---@param self FirstAid
---@return number
function FirstAid:getProgress()
	return self._uses / config.reviveUses
end

return FirstAid
