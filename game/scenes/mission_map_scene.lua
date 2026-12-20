local class = require("core.class")
local Scene = require("core.nodes.scene")

local MissionMap = require("game.mission_map.mission_map")
local MissionMapView = require("game.mission_map.mission_map_view")

---@class MissionMapScene : Scene
---@field _map MissionMap
---@field _view MissionMapView
---@field _hovered MissionStop?
local MissionMapScene = class(Scene)

local FLOOR_COUNT = 8

---@return MissionMapScene
function MissionMapScene.new()
	local self = setmetatable(Scene.new(), MissionMapScene)
	return self --[[@as MissionMapScene]]
end

---@param self MissionMapScene
function MissionMapScene:onEnter()
	self._map = MissionMap.new(FLOOR_COUNT, love.math.random)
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

	if button == 1 and stop then
		self._map:moveTo(stop.id)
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
