local class = require("core.class")
local Constants = require("constants")
local look = require("game.config.look")
local upgrades = require("game.content.upgrades")
local Scene = require("core.nodes.scene")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local UiLayer = require("core.ui.ui_layer")
local GameTime = require("game.agency.game_time")
local Headquarters = require("game.campaign.headquarters")

--- The agency's building: each upgrade, what it does now and next, and the button that starts it
---@class HeadquartersScene : Scene
---@field _headquarters Headquarters
---@field _standings Standings
---@field _audio Audio
---@field _onBack fun()
---@field _ui UiLayer The whole screen is UI
---@field _buttons Button[] One for each upgrade, in the order listed
---@field _backButton Button
---@field _mouseX number In the UI's coordinates
---@field _mouseY number
local HeadquartersScene = class(Scene)

local MARGIN = 10
local BUTTON_WIDTH = 120
local BUTTON_HEIGHT = 32
local LINE_HEIGHT = 20
--- The back button, then the lines about money and the job
local ROWS_TOP = MARGIN * 3 + BUTTON_HEIGHT + LINE_HEIGHT * 2
--- A row holds its name and three lines
local ROW_HEIGHT = LINE_HEIGHT * 4 + MARGIN
local MINUTES_PER_HOUR = 60
local ROW_LINE_COLOUR = { 0.4, 0.4, 0.45 }

---@param campaign Campaign
---@param audio Audio
---@param onBack fun()
---@return HeadquartersScene
function HeadquartersScene.new(campaign, audio, onBack)
	local self = setmetatable(Scene.new(), HeadquartersScene) --[[@as HeadquartersScene]]
	self._headquarters = campaign:getHeadquarters()
	self._standings = campaign:getStandings()
	self._audio = audio
	self._onBack = onBack
	self._ui = UiLayer.new(Constants.GAME_WIDTH, Constants.GAME_HEIGHT, look.fontSize)
	self._mouseX, self._mouseY = 0, 0
	self:resize(Constants.GAME_WIDTH, Constants.GAME_HEIGHT)
	return self
end

---@param self HeadquartersScene
---@param width number
---@param height number
function HeadquartersScene:resize(width, height)
	self._ui:resize(width, height)
	local uiWidth = self._ui:getSize()
	local right = uiWidth - BUTTON_WIDTH - MARGIN

	self._backButton = Button.new(Rect.new(right, MARGIN, BUTTON_WIDTH, BUTTON_HEIGHT), "Back", look.buttonColours)
	self._buttons = {}
	for index = 1, #upgrades do
		local top = ROWS_TOP + (index - 1) * ROW_HEIGHT + LINE_HEIGHT
		local bounds = Rect.new(right, top, BUTTON_WIDTH, BUTTON_HEIGHT)
		self._buttons[index] = Button.new(bounds, "Upgrade", look.buttonColours)
	end
end

--- One upgrade: its name and level, what it does now and next, and what that takes
---@param self HeadquartersScene
---@param index integer Its place in the list
---@param width number
function HeadquartersScene:_drawRow(index, width)
	local upgrade = upgrades[index]
	local top = ROWS_TOP + (index - 1) * ROW_HEIGHT
	love.graphics.setColor(ROW_LINE_COLOUR)
	love.graphics.line(MARGIN, top - MARGIN / 2, width - MARGIN, top - MARGIN / 2)

	love.graphics.setColor(look.highlightColour)
	love.graphics.print(upgrade.name .. ", level " .. self._headquarters:getLevel(upgrade.id), MARGIN, top)
	love.graphics.setColor(look.textColour)
	local now = upgrade.describe(self._headquarters:getEffects(upgrade.id))
	love.graphics.print("Now: " .. now, MARGIN, top + LINE_HEIGHT)

	local next = self._headquarters:getNext(upgrade.id)
	if next then
		love.graphics.print("Next: " .. upgrade.describe(next), MARGIN, top + LINE_HEIGHT * 2)
		local takes = string.format("Costs %d, takes %s", next.cost, GameTime.length(next.hours * MINUTES_PER_HOUR))
		love.graphics.print(takes, MARGIN, top + LINE_HEIGHT * 3)
	end

	local button = self._buttons[index]
	local problem = self._headquarters:problemWith(upgrade.id)
	button:draw(not problem and button:contains(self._mouseX, self._mouseY), problem ~= nil)
	if problem then
		love.graphics.setColor(look.dangerColour)
		-- Under the button, against the same edge
		local problemTop = top + LINE_HEIGHT + BUTTON_HEIGHT + MARGIN / 2
		love.graphics.printf(problem, 0, problemTop, width - MARGIN, "right")
	end
end

---@param self HeadquartersScene
function HeadquartersScene:_drawUi()
	local width = self._ui:getSize()
	self._backButton:draw(self._backButton:contains(self._mouseX, self._mouseY))

	love.graphics.setColor(look.textColour)
	love.graphics.print("Headquarters, size " .. self._headquarters:getBuilding(), MARGIN, MARGIN * 2)
	love.graphics.print("Money " .. self._standings:getMoney(), MARGIN, MARGIN * 2 + BUTTON_HEIGHT)
	local job = self._headquarters:getJob()
	local words = "No job under way"
	if job then
		local left = GameTime.length(self._headquarters:getTimeLeft() --[[@as number]])
		words = "Building: " .. Headquarters.jobName(job) .. ", " .. left .. " left"
	end
	love.graphics.print(words, MARGIN, MARGIN * 2 + BUTTON_HEIGHT + LINE_HEIGHT)

	for index = 1, #upgrades do
		self:_drawRow(index, width)
	end
end

---@param self HeadquartersScene
function HeadquartersScene:draw()
	self._ui:draw(function()
		self:_drawUi()
	end)
end

---@param self HeadquartersScene
---@param command Command
function HeadquartersScene:command(command)
	if command.name ~= "confirm" then
		return
	end

	local x, y = self._ui:fromScreen(command.x, command.y)
	if self._backButton:contains(x, y) then
		self._audio:play("click")
		self._onBack()
		return
	end

	for index, button in ipairs(self._buttons) do
		if button:contains(x, y) and self._headquarters:upgrade(upgrades[index].id) then
			self._audio:play("click")
		end
	end
end

---@param self HeadquartersScene
---@param x number
---@param y number
---@param _dx number
---@param _dy number
function HeadquartersScene:mousemoved(x, y, _dx, _dy)
	self._mouseX, self._mouseY = self._ui:fromScreen(x, y)
end

return HeadquartersScene
