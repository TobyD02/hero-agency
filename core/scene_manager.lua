local class = require("core.class")
local Log = require("core.log")

---@class SceneManager
---@field _input Input
---@field _current Scene?
local SceneManager = class()

---@param input Input
---@return SceneManager
function SceneManager.new(input)
	local self = setmetatable({ _input = input }, SceneManager)
	return self --[[@as SceneManager]]
end

---@param scene Scene
function SceneManager:load(scene)
	if self._current then
		self._current:onExit()
	end

	-- A button held across the switch does nothing in the new scene
	self._input:reset()
	self._current = scene
	self._current:onEnter(self._input)
end

---@param dt number
function SceneManager:update(dt)
	if self._current then
		self._current:update(dt)
	end
end

function SceneManager:draw()
	if self._current then
		self._current:draw()
	end
end

---@param command Command?
function SceneManager:_send(command)
	if command and self._current then
		Log.debug("Command", { name = command.name, x = command.x, y = command.y })
		self._current:command(command)
	end
end

---@param key string
function SceneManager:keypressed(key)
	self:_send(self._input:keypressed(key))
end

---@param x number
---@param y number
function SceneManager:wheelmoved(x, y)
	if self._current then
		self._current:wheelmoved(x, y)
	end
end

---@param x number
---@param y number
---@param button integer
function SceneManager:mousepressed(x, y, button)
	self:_send(self._input:mousepressed(x, y, button))
end

---@param x number
---@param y number
---@param button integer
function SceneManager:mousereleased(x, y, button)
	self:_send(self._input:mousereleased(x, y, button))
end

---@param x number
---@param y number
---@param dx number
---@param dy number
function SceneManager:mousemoved(x, y, dx, dy)
	self._input:mousemoved(x, y)
	if self._current then
		self._current:mousemoved(x, y, dx, dy)
	end
end

return SceneManager
