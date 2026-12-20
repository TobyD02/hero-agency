local class = require("core.class")
---@class SceneManager
---@field _current Scene?
local SceneManager = class()

---@return SceneManager
function SceneManager.new()
	local self = setmetatable({}, SceneManager)
	return self --[[@as SceneManager]]
end

---@param scene Scene
function SceneManager:load(scene)
	if self._current then
		self._current:onExit()
	end

	self._current = scene
	self._current:onEnter()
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

---@param key string
function SceneManager:keypressed(key)
	if self._current then
		self._current:keypressed(key)
	end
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
---@param button number
function SceneManager:mousepressed(x, y, button)
	if self._current then
		self._current:mousepressed(x, y, button)
	end
end

---@param x number
---@param y number
---@param button number
function SceneManager:mousereleased(x, y, button)
	if self._current then
		self._current:mousereleased(x, y, button)
	end
end

---@param x number
---@param y number
---@param dx number
---@param dy number
function SceneManager:mousemoved(x, y, dx, dy)
	if self._current then
		self._current:mousemoved(x, y, dx, dy)
	end
end

return SceneManager
