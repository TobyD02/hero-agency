local class = require("core.class")
local Log = require("core.log")

---@class SceneManager
---@field _input Input
---@field _viewport Viewport
---@field _appCommands table<string, fun()> Commands handled here, whatever the scene
---@field _current Scene?
local SceneManager = class()

--- Scenes draw and get the mouse in the viewport's picture, whatever the window's size
---@param input Input
---@param viewport Viewport
---@param appCommands table<string, fun()>? By command name. Scenes are not given these.
---@return SceneManager
function SceneManager.new(input, viewport, appCommands)
	local self = setmetatable({ _input = input, _viewport = viewport, _appCommands = appCommands or {} }, SceneManager)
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
		self._viewport:draw(function()
			self._current:draw()
		end)
	end
end

--- The window changed size
---@param width number
---@param height number
function SceneManager:resize(width, height)
	self._viewport:resize(width, height)
end

---@param command Command?
function SceneManager:_send(command)
	if not command then
		return
	end

	Log.debug("Command", { name = command.name, x = command.x, y = command.y })
	local appCommand = self._appCommands[command.name]
	if appCommand then
		appCommand()
	elseif self._current then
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
	x, y = self._viewport:toPicture(x, y)
	self:_send(self._input:mousepressed(x, y, button))
end

---@param x number
---@param y number
---@param button integer
function SceneManager:mousereleased(x, y, button)
	x, y = self._viewport:toPicture(x, y)
	self:_send(self._input:mousereleased(x, y, button))
end

---@param x number
---@param y number
---@param dx number
---@param dy number
function SceneManager:mousemoved(x, y, dx, dy)
	local pictureX, pictureY = self._viewport:toPicture(x, y)
	self._input:mousemoved(pictureX, pictureY)
	if self._current then
		-- A distance is the difference of two points, so the bars don't count
		local fromX, fromY = self._viewport:toPicture(x - dx, y - dy)
		self._current:mousemoved(pictureX, pictureY, pictureX - fromX, pictureY - fromY)
	end
end

return SceneManager
