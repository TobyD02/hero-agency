local class = require("core.class")
local Constants = require("constants")
local look = require("game.config.look")
local Scene = require("core.nodes.scene")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local UiLayer = require("core.ui.ui_layer")
local AbilityText = require("game.people.ability_text")
local Advice = require("game.people.advice")
local Growth = require("game.people.growth")
local Profile = require("game.people.profile")
local Roles = require("game.people.roles")
local statList = require("game.people.stats")
local AbilityOffer = require("game.team.ability_offer")

--- One hero's growth: their level, the points to put into stats, what that comes to and any abilities
--- offered
---@class HeroScene : Scene
---@field _person Person
---@field _audio Audio
---@field _onBack fun()
---@field _ui UiLayer The whole screen is UI
---@field _offer AbilityOffer
---@field _backButton Button
---@field _statButtons table<StatName, Button>
---@field _mouseX number In the UI's coordinates
---@field _mouseY number
local HeroScene = class(Scene)

local MARGIN = 10
local BUTTON_WIDTH = 120
local BUTTON_HEIGHT = 32
local LINE_HEIGHT = 22
--- Below the Back button, the name, the level and the points to spend
local STATS_TOP = 130
local STAT_HEIGHT = 30
local STAT_VALUE_LEFT = 130
local RAISE_LEFT = 170
local RAISE_SIZE = 24
--- Where a stat worth raising is marked
local HINT_LEFT = 204
--- Where the second column starts
local DETAILS_LEFT = 300
local OFFER_LEFT = 640

---@param person Person
---@param audio Audio
---@param onBack fun()
---@return HeroScene
function HeroScene.new(person, audio, onBack)
	local self = setmetatable(Scene.new(), HeroScene) --[[@as HeroScene]]
	self._person = person
	self._audio = audio
	self._onBack = onBack
	self._ui = UiLayer.new(Constants.GAME_WIDTH, Constants.GAME_HEIGHT, look.fontSize)
	self._mouseX, self._mouseY = 0, 0
	self._offer = AbilityOffer.new(person, OFFER_LEFT, STATS_TOP)

	self._statButtons = {}
	for index, stat in ipairs(statList) do
		local bounds = Rect.new(MARGIN + RAISE_LEFT, STATS_TOP + (index - 1) * STAT_HEIGHT, RAISE_SIZE, RAISE_SIZE)
		self._statButtons[stat.name] = Button.new(bounds, "+", look.buttonColours)
	end
	self:resize(Constants.GAME_WIDTH, Constants.GAME_HEIGHT)
	return self
end

---@param self HeroScene
---@param width number
---@param height number
function HeroScene:resize(width, height)
	self._ui:resize(width, height)
	local uiWidth = self._ui:getSize()
	local back = Rect.new(uiWidth - BUTTON_WIDTH - MARGIN, MARGIN, BUTTON_WIDTH, BUTTON_HEIGHT)
	self._backButton = Button.new(back, "Back", look.buttonColours)
end

---@param self HeroScene
function HeroScene:_drawStats()
	local person = self._person
	local spent = person.unspentPoints == 0
	local wanted = Advice.stats(person)
	for index, stat in ipairs(statList) do
		local top = STATS_TOP + (index - 1) * STAT_HEIGHT
		local textTop = top + (RAISE_SIZE - love.graphics.getFont():getHeight()) / 2
		love.graphics.setColor(look.textColour)
		love.graphics.print((stat.name:gsub("^%l", string.upper)), MARGIN, textTop)
		love.graphics.print(tostring(person.stats[stat.name]), MARGIN + STAT_VALUE_LEFT, textTop)
		local button = self._statButtons[stat.name]
		button:draw(not spent and button:contains(self._mouseX, self._mouseY), spent)
		if wanted[stat.name] then
			love.graphics.setColor(look.highlightColour)
			love.graphics.print("Suggested", MARGIN + HINT_LEFT, textTop)
		end
	end

	love.graphics.setColor(look.highlightColour)
	local below = STATS_TOP + #statList * STAT_HEIGHT + MARGIN
	love.graphics.printf(Advice.describe(person), MARGIN, below, DETAILS_LEFT - MARGIN * 3)
end

--- What the stats come to, and the abilities as this hero would use them
---@param self HeroScene
function HeroScene:_drawDetails()
	local profile = Profile.derive(self._person)
	local lines = {
		string.format("Health %d", profile.health),
		string.format("Stamina %d, %.1f back a second", profile.stamina, profile.staminaRecovery),
		string.format("Focus %d", profile.focus),
		string.format("Avoids %d%% of hits", profile.avoidChance * 100),
		string.format("Speed %.1f", profile.speed),
		"",
	}
	for _, ability in ipairs(profile.abilities) do
		table.insert(lines, ability.name .. "  " .. AbilityText.effect(ability) .. ". " .. AbilityText.cost(ability))
	end

	love.graphics.setColor(look.textColour)
	for index, line in ipairs(lines) do
		love.graphics.print(line, DETAILS_LEFT, STATS_TOP + (index - 1) * LINE_HEIGHT)
	end
end

---@param self HeroScene
function HeroScene:draw()
	self._ui:draw(function()
		local person = self._person
		self._backButton:draw(self._backButton:contains(self._mouseX, self._mouseY))

		love.graphics.setColor(look.highlightColour)
		love.graphics.print(person.firstName .. " " .. person.lastName, MARGIN, MARGIN * 2 + BUTTON_HEIGHT)
		love.graphics.setColor(look.textColour)
		local level = string.format(
			"%s    Level %d    Experience %d of %d",
			Roles.get(Profile.derive(person).role).label,
			person.level,
			person.experience,
			Growth.needed(person.level)
		)
		love.graphics.print(level, MARGIN, MARGIN * 2 + BUTTON_HEIGHT + LINE_HEIGHT)
		love.graphics.print("Stat points to spend: " .. person.unspentPoints, MARGIN, MARGIN * 2 + BUTTON_HEIGHT + LINE_HEIGHT * 2)

		self:_drawStats()
		self:_drawDetails()
		self._offer:draw(self._mouseX, self._mouseY)
	end)
end

---@param self HeroScene
---@param command Command
function HeroScene:command(command)
	if command.name ~= "confirm" then
		return
	end

	local x, y = self._ui:fromScreen(command.x, command.y)
	if self._backButton:contains(x, y) then
		self._audio:play("click")
		self._onBack()
		return
	end
	if self._offer:press(x, y) then
		self._audio:play("click")
		return
	end
	for stat, button in pairs(self._statButtons) do
		if button:contains(x, y) and Growth.spend(self._person, stat) then
			self._audio:play("click")
			return
		end
	end
end

---@param self HeroScene
---@param x number
---@param y number
---@param _dx number
---@param _dy number
function HeroScene:mousemoved(x, y, _dx, _dy)
	self._mouseX, self._mouseY = self._ui:fromScreen(x, y)
end

return HeroScene
