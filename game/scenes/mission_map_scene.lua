local class = require("core.class")
local Scene = require("core.nodes.scene")
local characters = require("game.incident.characters")

local MissionMapView = require("game.mission_map.mission_map_view")

---@class MissionMapScene : Scene
---@field _map MissionMap
---@field _squad Squad
---@field _onStopEntered fun(stop: MissionStop)
---@field _view MissionMapView
---@field _hovered MissionStop?
local MissionMapScene = class(Scene)

local MARGIN = 24
local LINE_HEIGHT = 20

---@param map MissionMap
---@param squad Squad
---@param onStopEntered fun(stop: MissionStop) Called after moving to a stop
---@return MissionMapScene
function MissionMapScene.new(map, squad, onStopEntered)
	local self = setmetatable(Scene.new(), MissionMapScene) --[[@as MissionMapScene]]
	self._map = map
	self._squad = squad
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
	local failed = self._squad:isDown()
	self._view:draw(self._hovered, failed)

	love.graphics.setColor(1, 1, 1)
	love.graphics.print("Squad", MARGIN, MARGIN)
	for index, member in ipairs(self._squad:getMembers()) do
		local health = member.health > 0 and member.health .. " / " .. characters.hero.health or "Down"
		love.graphics.print("Hero " .. index .. ": " .. health, MARGIN, MARGIN + index * LINE_HEIGHT)
	end

	if failed then
		love.graphics.setColor(0.85, 0.3, 0.3)
		local below = #self._squad:getMembers() + 2
		love.graphics.print("Mission failed", MARGIN, MARGIN + below * LINE_HEIGHT)
	end
end

---@param self MissionMapScene
---@param x number
---@param y number
---@param button number
function MissionMapScene:mousepressed(x, y, button)
	local stop = self._view:stopAt(x, y)

	if button == 1 and not self._squad:isDown() and stop and self._map:moveTo(stop.id) then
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
