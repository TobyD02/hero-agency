local class = require("core.class")
local Constants = require("constants")
local look = require("game.config.look")
local Scene = require("core.nodes.scene")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local UiLayer = require("core.ui.ui_layer")

--- How a finished mission went
---@class SummaryScene : Scene
---@field _completed boolean
---@field _scorer Scorer
---@field _audio Audio
---@field _onMissionDone fun()
---@field _button Button
---@field _mouseX number
---@field _mouseY number
---@field _ui UiLayer The whole screen is UI
local SummaryScene = class(Scene)

local BUTTON_WIDTH = 160
local BUTTON_HEIGHT = 48
-- Tops are measured from the middle of the window
local TITLE_TOP = -160
local RESULTS_TOP = -100
local LINE_HEIGHT = 28
local BUTTON_TOP = 40

---@param completed boolean Whether the boss was beaten, rather than the squad going down
---@param scorer Scorer
---@param audio Audio
---@param onMissionDone fun()
---@return SummaryScene
function SummaryScene.new(completed, scorer, audio, onMissionDone)
	local self = setmetatable(Scene.new(), SummaryScene) --[[@as SummaryScene]]
	self._completed = completed
	self._scorer = scorer
	self._audio = audio
	self._onMissionDone = onMissionDone

	self._ui = UiLayer.new(Constants.GAME_WIDTH, Constants.GAME_HEIGHT, look.fontSize)
	self:resize(Constants.GAME_WIDTH, Constants.GAME_HEIGHT)
	self._mouseX, self._mouseY = 0, 0

	return self
end

function SummaryScene:draw()
	self._ui:draw(function()
		self:_drawUi()
	end)
end

---@param self SummaryScene
---@param width number
---@param height number
function SummaryScene:resize(width, height)
	self._ui:resize(width, height)

	local uiWidth, uiHeight = self._ui:getSize()
	local bounds = Rect.new((uiWidth - BUTTON_WIDTH) / 2, uiHeight / 2 + BUTTON_TOP, BUTTON_WIDTH, BUTTON_HEIGHT)
	self._button = Button.new(bounds, "Back to agency", look.buttonColours)
end

---@param self SummaryScene
function SummaryScene:_drawUi()
	local width, height = self._ui:getSize()
	local middle = height / 2

	if self._completed then
		love.graphics.setColor(look.highlightColour)
	else
		love.graphics.setColor(look.dangerColour)
	end
	local title = self._completed and "Mission complete" or "Mission failed"
	love.graphics.printf(title, 0, middle + TITLE_TOP, width, "center")

	love.graphics.setColor(look.textColour)
	local results = {
		"Points: " .. self._scorer:getPoints(),
		"Civilians saved: " .. self._scorer:getCiviliansSaved(),
		"Villains defeated: " .. self._scorer:getVillainsDefeated(),
	}
	for index, line in ipairs(results) do
		love.graphics.printf(line, 0, middle + RESULTS_TOP + (index - 1) * LINE_HEIGHT, width, "center")
	end

	self._button:draw(self._button:contains(self._ui:fromScreen(self._mouseX, self._mouseY)))
end

---@param self SummaryScene
---@param command Command
function SummaryScene:command(command)
	if command.name == "confirm" and self._button:contains(self._ui:fromScreen(command.x, command.y)) then
		self._audio:play("click")
		self._onMissionDone()
	end
end

---@param self SummaryScene
---@param x number
---@param y number
---@param _dx number
---@param _dy number
function SummaryScene:mousemoved(x, y, _dx, _dy)
	self._mouseX, self._mouseY = x, y
end

return SummaryScene
