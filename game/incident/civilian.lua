local characters = require("game.config.characters")
local class = require("core.class")
local config = require("game.config.incident")
local FocusPool = require("game.incident.focus_pool")
local Log = require("core.log")
local Vec2 = require("core.math.vec2")

--- Someone for the heroes to save. They stay on their tile until they are.
---@class Civilian
---@field _name string What the logs call them
---@field _position Vec2
---@field _saver Unit? The hero whose save is under way
---@field _progress number Seconds spent on that save
---@field _saved boolean
---@field _focus FocusPool Like anyone, though they have no ability to spend it on
local Civilian = class()

---@param tile Vec2
---@param name string? What the logs call them
---@return Civilian
function Civilian.new(tile, name)
	local x, y = tile:xy()
	local self = setmetatable({ _name = name or "civilian", _position = Vec2.new(x, y), _progress = 0, _saved = false }, Civilian)
	self._focus = FocusPool.new(characters.civilian.focus, characters.civilian.focusRecovery)
	return self --[[@as Civilian]]
end

---@param self Civilian
---@return string
function Civilian:getName()
	return self._name
end

---@param self Civilian
---@return FocusPool
function Civilian:getFocus()
	return self._focus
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

---@param self Civilian
---@param hero Unit
---@return boolean
function Civilian:isBeingSavedByOther(hero)
	return self._saver ~= nil and self._saver ~= hero
end

--- Spends time saving them. Only one hero's save runs at a time: others add nothing to it.
--- Reach is not checked.
---@param self Civilian
---@param saver Unit
---@param dt number
function Civilian:save(saver, dt)
	if self._saved then
		return
	end
	if not self._saver then
		self._saver = saver
		Log.debug("Save started", { civilian = self._name, by = saver:getName() })
	end
	if self._saver ~= saver then
		return
	end

	self._progress = math.min(config.saveTime, self._progress + dt)
	self._saved = self._progress >= config.saveTime
	if self._saved then
		Log.info("Civilian saved", { civilian = self._name, by = saver:getName() })
	end
end

--- Loses the progress made, if it was this hero's save
---@param self Civilian
---@param saver Unit
function Civilian:release(saver)
	if self._saver == saver then
		if not self._saved then
			Log.debug("Save interrupted", { civilian = self._name, by = saver:getName() })
		end
		self._saver = nil
		self._progress = 0
	end
end

return Civilian
