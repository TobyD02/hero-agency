local class = require("core.class")
local Constants = require("constants")
local look = require("game.config.look")
local Scene = require("core.nodes.scene")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local UiLayer = require("core.ui.ui_layer")

--- The end of a campaign: the world has no Hope left
---@class GameOverScene : Scene
---@field _audio Audio
---@field _onNewCampaign fun()
---@field _button Button
---@field _mouseX number
---@field _mouseY number
---@field _ui UiLayer The whole screen is UI
local GameOverScene = class(Scene)

local BUTTON_WIDTH = 160
local BUTTON_HEIGHT = 48
-- Tops are measured from the middle of the window
local TITLE_TOP = -100
local TEXT_TOP = -50
local BUTTON_TOP = 40

---@param audio Audio
---@param onNewCampaign fun()
---@return GameOverScene
function GameOverScene.new(audio, onNewCampaign)
	local self = setmetatable(Scene.new(), GameOverScene) --[[@as GameOverScene]]
	self._audio = audio
	self._onNewCampaign = onNewCampaign
	self._ui = UiLayer.new(Constants.GAME_WIDTH, Constants.GAME_HEIGHT, look.fontSize)
	self._mouseX, self._mouseY = 0, 0
	self:resize(Constants.GAME_WIDTH, Constants.GAME_HEIGHT)

	return self
end

---@param self GameOverScene
---@param width number
---@param height number
function GameOverScene:resize(width, height)
	self._ui:resize(width, height)

	local uiWidth, uiHeight = self._ui:getSize()
	local bounds = Rect.new((uiWidth - BUTTON_WIDTH) / 2, uiHeight / 2 + BUTTON_TOP, BUTTON_WIDTH, BUTTON_HEIGHT)
	self._button = Button.new(bounds, "New campaign", look.buttonColours)
end

---@param self GameOverScene
function GameOverScene:draw()
	self._ui:draw(function()
		local width, height = self._ui:getSize()
		local middle = height / 2

		love.graphics.setColor(look.dangerColour)
		love.graphics.printf("Game over", 0, middle + TITLE_TOP, width, "center")
		love.graphics.setColor(look.textColour)
		love.graphics.printf("The world has lost all Hope.", 0, middle + TEXT_TOP, width, "center")

		self._button:draw(self._button:contains(self._ui:fromScreen(self._mouseX, self._mouseY)))
	end)
end

---@param self GameOverScene
---@param command Command
function GameOverScene:command(command)
	if command.name == "confirm" and self._button:contains(self._ui:fromScreen(command.x, command.y)) then
		self._audio:play("click")
		self._onNewCampaign()
	end
end

---@param self GameOverScene
---@param x number
---@param y number
---@param _dx number
---@param _dy number
function GameOverScene:mousemoved(x, y, _dx, _dy)
	self._mouseX, self._mouseY = x, y
end

return GameOverScene
