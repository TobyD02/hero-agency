local class = require("core.class")
local Scene = require("core.nodes.scene")

local MissionMapView = require("game.mission_map.mission_map_view")

---@class MissionMapScene : Scene
---@field _map MissionMap
---@field _onStopEntered fun(stop: MissionStop)
---@field _view MissionMapView
---@field _hovered MissionStop?
local MissionMapScene = class(Scene)

---@param map MissionMap
---@param onStopEntered fun(stop: MissionStop) Called after moving to a stop
---@return MissionMapScene
function MissionMapScene.new(map, onStopEntered)
	local self = setmetatable(Scene.new(), MissionMapScene) --[[@as MissionMapScene]]
	self._map = map
	self._onStopEntered = onStopEntered
	return self
end

---@param self MissionMapScene
function MissionMapScene:onEnter()
	self._view = MissionMapView.new(self._map)
	self._hovered = nil
end

---@param self MissionMapScene
function MissionMapScene:draw()
	self._view:draw(self._hovered)
end

---@param self MissionMapScene
---@param x number
---@param y number
---@param button number
function MissionMapScene:mousepressed(x, y, button)
	local stop = self._view:stopAt(x, y)

	if button == 1 and stop and self._map:moveTo(stop.id) then
		self._onStopEntered(stop)
	end
end

---@param self MissionMapScene
---@param x number
---@param y number
---@param _dx number
---@param _dy number
function MissionMapScene:mousemoved(x, y, _dx, _dy)
	self._hovered = self._view:stopAt(x, y)
end

return MissionMapScene
