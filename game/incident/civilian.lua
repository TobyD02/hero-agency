local class = require("core.class")
local config = require("game.config.incident")
local Vec2 = require("core.math.vec2")

--- Someone for the heroes to save. They stay on their tile until they are.
---@class Civilian
---@field _position Vec2
---@field _saver Unit? The hero whose save is under way
---@field _progress number Seconds spent on that save
---@field _saved boolean
local Civilian = class()

---@param tile Vec2
---@return Civilian
function Civilian.new(tile)
	local x, y = tile:xy()
	local self = setmetatable({ _position = Vec2.new(x, y), _progress = 0, _saved = false }, Civilian)
	return self --[[@as Civilian]]
end

---@param self Civilian
---@return Vec2
function Civilian:getPosition()
	return self._position
end

--- The tile a hero has to get next to
---@param self Civilian
---@return Vec2
function Civilian:getNextTile()
	return self._position
end

---@param self Civilian
---@return boolean
function Civilian:isSaved()
	return self._saved
end

--- How far the save under way has got, from 0 to 1
---@param self Civilian
---@return number
function Civilian:getProgress()
	return self._progress / config.saveTime
end

--- Spends time saving them. Only one hero's save runs at a time: others add nothing to it.
--- Reach is not checked.
---@param self Civilian
---@param saver Unit
---@param dt number
function Civilian:save(saver, dt)
	self._saver = self._saver or saver
	if self._saver ~= saver or self._saved then
		return
	end

	self._progress = math.min(config.saveTime, self._progress + dt)
	self._saved = self._progress >= config.saveTime
end

--- Loses the progress made, if it was this hero's save
---@param self Civilian
---@param saver Unit
function Civilian:release(saver)
	if self._saver == saver then
		self._saver = nil
		self._progress = 0
	end
end

return Civilian
