local class = require("core.class")
local look = require("game.config.look")
local Scene = require("core.nodes.scene")
local characters = require("game.config.characters")
local Constants = require("constants")
local Camera = require("core.nodes.camera")
local UiLayer = require("core.ui.ui_layer")

local MissionMapView = require("game.mission_map.mission_map_view")

---@class MissionMapScene : Scene
---@field _map MissionMap
---@field _squad Squad
---@field _audio Audio
---@field _onStopEntered fun(stop: MissionStop)
---@field _view MissionMapView
---@field _hovered MissionStop?
---@field _camera Camera
---@field _ui UiLayer
local MissionMapScene = class(Scene)

local MARGIN = 24
local LINE_HEIGHT = 20
local LABEL_WIDTH = 80
local LABEL_GAP = 8

---@param map MissionMap
---@param squad Squad
---@param audio Audio
---@param onStopEntered fun(stop: MissionStop) Called after moving to a stop
---@return MissionMapScene
function MissionMapScene.new(map, squad, audio, onStopEntered)
	local self = setmetatable(Scene.new(), MissionMapScene) --[[@as MissionMapScene]]
	self._map = map
	self._squad = squad
	self._audio = audio
	self._onStopEntered = onStopEntered
	self._camera = Camera.new(Constants.GAME_WIDTH, Constants.GAME_HEIGHT)
	self._ui = UiLayer.new(Constants.GAME_WIDTH, Constants.GAME_HEIGHT, look.fontSize)
	return self
end

---@param self MissionMapScene
function MissionMapScene:onEnter()
	self._view = MissionMapView.new(self._map)
	self._hovered = nil
end

---@param self MissionMapScene
---@param width number
---@param height number
function MissionMapScene:resize(width, height)
	self._camera:resize(width, height)
	self._ui:resize(width, height)
end

---@param self MissionMapScene
function MissionMapScene:draw()
	self._camera:draw(function()
		self._view:draw(self._hovered)
	end)
	self._ui:draw(function()
		self:_drawUi()
	end)
end

---@param self MissionMapScene
function MissionMapScene:_drawUi()
	if self._hovered then
		local name, worldX, worldY = self._view:getLabel(self._hovered)
		local x, y = self._ui:fromScreen(self._camera:toScreen(worldX, worldY))
		local textHeight = love.graphics.getFont():getHeight()
		love.graphics.setColor(look.textColour)
		love.graphics.printf(name, x - LABEL_GAP - LABEL_WIDTH, y - textHeight / 2, LABEL_WIDTH, "right")
	end

	love.graphics.setColor(look.textColour)
	love.graphics.print("Squad", MARGIN, MARGIN)
	for index, member in ipairs(self._squad:getMembers()) do
		local health = member.health > 0 and member.health .. " / " .. characters.hero.health or "Down"
		love.graphics.print("Hero " .. index .. ": " .. health, MARGIN, MARGIN + index * LINE_HEIGHT)
	end
end

---@param self MissionMapScene
---@param command Command
function MissionMapScene:command(command)
	if command.name ~= "confirm" then
		return
	end

	local stop = self._view:stopAt(self._camera:toWorld(command.x, command.y))

	if stop and self._map:moveTo(stop.id) then
		self._audio:play("click")
		self._onStopEntered(stop)
	end
end

---@param self MissionMapScene
---@param x number
---@param y number
---@param _dx number
---@param _dy number
function MissionMapScene:mousemoved(x, y, _dx, _dy)
	self._hovered = self._view:stopAt(self._camera:toWorld(x, y))
end

return MissionMapScene
