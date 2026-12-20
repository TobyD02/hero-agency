local class = require("core.class")
local Constants = require("constants")
local look = require("game.config.look")
local Scene = require("core.nodes.scene")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")

--- How a finished mission went
---@class SummaryScene : Scene
---@field _completed boolean
---@field _scorer Scorer
---@field _onNewMission fun()
---@field _button Button
---@field _mouseX number
---@field _mouseY number
local SummaryScene = class(Scene)

local BUTTON_WIDTH = 160
local BUTTON_HEIGHT = 48
local TITLE_TOP = 200
local RESULTS_TOP = 260
local LINE_HEIGHT = 28
local BUTTON_TOP = 400

---@param completed boolean Whether the boss was beaten, rather than the squad going down
---@param scorer Scorer
---@param onNewMission fun()
---@return SummaryScene
function SummaryScene.new(completed, scorer, onNewMission)
	local self = setmetatable(Scene.new(), SummaryScene) --[[@as SummaryScene]]
	self._completed = completed
	self._scorer = scorer
	self._onNewMission = onNewMission

	local left = (Constants.WINDOW_WIDTH - BUTTON_WIDTH) / 2
	local bounds = Rect.new(left, BUTTON_TOP, BUTTON_WIDTH, BUTTON_HEIGHT)
	self._button = Button.new(bounds, "New mission", look.buttonColours)
	self._mouseX, self._mouseY = 0, 0

	return self
end

function SummaryScene:draw()
	if self._completed then
		love.graphics.setColor(look.highlightColour)
	else
		love.graphics.setColor(look.dangerColour)
	end
	local title = self._completed and "Mission complete" or "Mission failed"
	love.graphics.printf(title, 0, TITLE_TOP, Constants.WINDOW_WIDTH, "center")

	love.graphics.setColor(look.textColour)
	local results = {
		"Points: " .. self._scorer:getPoints(),
		"Civilians saved: " .. self._scorer:getCiviliansSaved(),
		"Villains defeated: " .. self._scorer:getVillainsDefeated(),
	}
	for index, line in ipairs(results) do
		love.graphics.printf(line, 0, RESULTS_TOP + (index - 1) * LINE_HEIGHT, Constants.WINDOW_WIDTH, "center")
	end

	self._button:draw(self._button:contains(self._mouseX, self._mouseY))
end

---@param self SummaryScene
---@param command Command
function SummaryScene:command(command)
	if command.name == "confirm" and self._button:contains(command.x, command.y) then
		self._onNewMission()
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
