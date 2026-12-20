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

---@param x number
---@param y number
function SceneManager:wheelmoved(x, y)
	if self._current then
		self._current:wheelmoved(x, y)
	end
end

return SceneManager
