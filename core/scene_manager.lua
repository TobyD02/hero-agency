local Scene = require("core.nodes.scene")

---@class SceneManager
---@field _current Scene|nil
local SceneManager = {}
SceneManager.__index = SceneManager

---@generic TSceneManager : SceneManager
---@param self TSceneManager
---@return TSceneManager
function SceneManager:new()
	local obj = {}

	setmetatable(obj, self)
	return obj
end

---@param scene Scene
function SceneManager:load(scene)
	if self._current then
		self._current:onExit()
	end

	self._current = scene
	self._current:onEnter()
end

function SceneManager:update(dt)
	if self._current then
		self._current:update(dt)
	end
end

function SceneManager:draw(dt)
	if self._current then
		self._current:draw(dt)
	end
end

function SceneManager:wheelmoved(x, y)
	if self._current then
		self._current:wheelmoved(x, y)
	end
end

return SceneManager
