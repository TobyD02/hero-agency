local class = require("core.class")
local Scene = require("core.nodes.scene")
local Constants = require("constants")
local Incident = require("game.incident.incident")
local IncidentView = require("game.incident.incident_view")
local Layout = require("game.incident.layout")
local warehouse = require("game.incident.layouts.warehouse")
local Vec2 = require("core.math.vec2")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")

---@class IncidentScene : Scene
---@field _stopType MissionStopType
---@field _onFinished fun(outcome: IncidentOutcome)
---@field _buttons table<IncidentOutcome, Button>
---@field _mouseX number
---@field _mouseY number
---@field _incident Incident
---@field _view IncidentView
local IncidentScene = class(Scene)

local BUTTON_WIDTH = 160
local BUTTON_HEIGHT = 48
local BUTTON_GAP = 24

---@param stopType MissionStopType
---@param onFinished fun(outcome: IncidentOutcome)
---@return IncidentScene
function IncidentScene.new(stopType, onFinished)
	local self = setmetatable(Scene.new(), IncidentScene) --[[@as IncidentScene]]
	self._stopType = stopType
	self._onFinished = onFinished

	local centre = Constants.WINDOW_WIDTH / 2
	local top = Constants.WINDOW_HEIGHT - BUTTON_HEIGHT - BUTTON_GAP
	local winBounds = Rect.new(centre - BUTTON_WIDTH - BUTTON_GAP / 2, top, BUTTON_WIDTH, BUTTON_HEIGHT)
	local loseBounds = Rect.new(centre + BUTTON_GAP / 2, top, BUTTON_WIDTH, BUTTON_HEIGHT)
	self._buttons = { won = Button.new(winBounds, "Win"), lost = Button.new(loseBounds, "Lose") }
	self._mouseX, self._mouseY = 0, 0

	return self
end

function IncidentScene:onEnter()
	self._incident = Incident.new(Layout.new(warehouse))
	self._view = IncidentView.new(self._incident)
end

function IncidentScene:draw()
	self._view:draw()

	for _, button in pairs(self._buttons) do
		button:draw(button:contains(self._mouseX, self._mouseY))
	end

	love.graphics.setColor(1, 1, 1)
	love.graphics.printf("Incident: " .. self._stopType, 0, BUTTON_GAP, Constants.WINDOW_WIDTH, "center")

	local time = self._incident:isPaused() and "Paused" or self._incident:isSlowed() and "Slow" or ""
	love.graphics.printf(time, 0, BUTTON_GAP * 2, Constants.WINDOW_WIDTH, "center")
	love.graphics.print("Click: select or move\nSpace: pause\nS: slow", BUTTON_GAP, Constants.WINDOW_HEIGHT - BUTTON_HEIGHT - BUTTON_GAP)
end

---@param self IncidentScene
---@param x number
---@param y number
---@param button number
function IncidentScene:mousepressed(x, y, button)
	if button ~= 1 then
		return
	end

	for outcome, outcomeButton in pairs(self._buttons) do
		if outcomeButton:contains(x, y) then
			self._onFinished(outcome)
			return
		end
	end

	local tileX, tileY = self._view:toTiles(x, y)
	local hero = self._incident:heroAt(tileX, tileY)

	if hero then
		self._incident:select(hero)
	else
		self._incident:orderMove(Vec2.new(math.floor(tileX + 0.5), math.floor(tileY + 0.5)))
	end
end

---@param self IncidentScene
---@param key string
function IncidentScene:keypressed(key)
	if key == "space" then
		self._incident:togglePause()
	elseif key == "s" then
		self._incident:toggleSlow()
	end
end

---@param self IncidentScene
---@param x number
---@param y number
---@param _dx number
---@param _dy number
function IncidentScene:mousemoved(x, y, _dx, _dy)
	self._mouseX, self._mouseY = x, y
end

---@param dt number
function IncidentScene:update(dt)
	self._incident:update(dt)
end

return IncidentScene
