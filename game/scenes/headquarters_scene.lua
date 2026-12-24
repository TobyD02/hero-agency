local class = require("core.class")
local Constants = require("constants")
local look = require("game.config.look")
local upgrades = require("game.content.upgrades")
local Scene = require("core.nodes.scene")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local UiLayer = require("core.ui.ui_layer")
local GameTime = require("game.agency.game_time")

--- The agency's building and the move to the next, and each upgrade, what it does now and next, with
--- the buttons that start them and the time left on those under way
---@class HeadquartersScene : Scene
---@field _headquarters Headquarters
---@field _standings Standings
---@field _audio Audio
---@field _onBack fun()
---@field _ui UiLayer The whole screen is UI
---@field _moveButton Button
---@field _buttons Button[] One for each upgrade, in the order listed
---@field _backButton Button
---@field _mouseX number In the UI's coordinates
---@field _mouseY number
local HeadquartersScene = class(Scene)

local MARGIN = 10
local BUTTON_WIDTH = 120
local BUTTON_HEIGHT = 32
local LINE_HEIGHT = 20
--- The back button, then the lines about money and the jobs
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
	---@param row integer From 0, from the top
	---@param label string
	---@return Button
	local function rowButton(row, label)
		local top = ROWS_TOP + row * ROW_HEIGHT + LINE_HEIGHT
		return Button.new(Rect.new(right, top, BUTTON_WIDTH, BUTTON_HEIGHT), label, look.buttonColours)
	end
	self._moveButton = rowButton(0, "Move")
	self._buttons = {}
	for index = 1, #upgrades do
		self._buttons[index] = rowButton(index, "Upgrade")
	end
end

--- A row's line across the top, its name and the lines under it
---@param row integer From 0, from the top
---@param width number
---@param name string
---@param lines string[]
local function drawText(row, width, name, lines)
	local top = ROWS_TOP + row * ROW_HEIGHT
	love.graphics.setColor(ROW_LINE_COLOUR)
	love.graphics.line(MARGIN, top - MARGIN / 2, width - MARGIN, top - MARGIN / 2)

	love.graphics.setColor(look.highlightColour)
	love.graphics.print(name, MARGIN, top)
	love.graphics.setColor(look.textColour)
	for index, line in ipairs(lines) do
		love.graphics.print(line, MARGIN, top + index * LINE_HEIGHT)
	end
end

--- A row's button, greyed when it can't be pressed. Under it is the time left on the row's job, or
--- else why it can't be.
---@param self HeadquartersScene
---@param row integer
---@param width number
---@param button Button
---@param problem string?
---@param job Job? The row's, if under way
function HeadquartersScene:_drawButton(row, width, button, problem, job)
	button:draw(not problem and button:contains(self._mouseX, self._mouseY), problem ~= nil)
	local words, colour = problem, look.dangerColour
	if job then
		local left = GameTime.length(self._headquarters:getTimeLeft(job))
		words, colour = "Under way, " .. left .. " left", look.highlightColour
	end
	if words then
		love.graphics.setColor(colour)
		-- Under the button, against the same edge
		local top = ROWS_TOP + row * ROW_HEIGHT + LINE_HEIGHT + BUTTON_HEIGHT + MARGIN / 2
		love.graphics.printf(words, 0, top, width - MARGIN, "right")
	end
end

--- What a job takes, in words
---@param job { cost: integer?, hours: integer? }
---@return string
local function takes(job)
	return string.format("Costs %d, takes %s", job.cost, GameTime.length(job.hours * MINUTES_PER_HOUR))
end

--- The building, and what the move to the next takes
---@param self HeadquartersScene
---@param width number
function HeadquartersScene:_drawBuilding(width)
	local headquarters = self._headquarters
	local name = headquarters:getBuildingName() .. ", size " .. headquarters:getBuilding()
	local move, nextName = headquarters:getNextMove()
	local lines = { "The biggest building there is" }
	if move then
		lines = {
			"Next: " .. nextName .. ". Harder calls come with it",
			"Needs " .. move.levels .. " upgrade levels, you have " .. headquarters:getUpgradeLevels(),
			takes(move),
		}
	end
	drawText(0, width, name, lines)
	local problem = headquarters:problemWithMove()
	self:_drawButton(0, width, self._moveButton, problem, headquarters:findJob("move"))
end

--- One upgrade: its name and level, what it does now and next, and what that takes
---@param self HeadquartersScene
---@param index integer Its place in the list, under the building
---@param width number
function HeadquartersScene:_drawUpgrade(index, width)
	local upgrade = upgrades[index]
	local lines = { "Now: " .. upgrade.describe(self._headquarters:getEffects(upgrade.id)) }
	local next = self._headquarters:getNext(upgrade.id)
	if next then
		table.insert(lines, "Next: " .. upgrade.describe(next))
		table.insert(lines, takes(next))
	end
	drawText(index, width, upgrade.name .. ", level " .. self._headquarters:getLevel(upgrade.id), lines)
	local problem = self._headquarters:problemWith(upgrade.id)
	local job = self._headquarters:findJob("upgrade", upgrade.id)
	self:_drawButton(index, width, self._buttons[index], problem, job)
end

---@param self HeadquartersScene
function HeadquartersScene:_drawUi()
	local width = self._ui:getSize()
	self._backButton:draw(self._backButton:contains(self._mouseX, self._mouseY))

	love.graphics.setColor(look.textColour)
	love.graphics.print("Headquarters", MARGIN, MARGIN * 2)
	love.graphics.print("Money " .. self._standings:getMoney(), MARGIN, MARGIN * 2 + BUTTON_HEIGHT)
	local count = #self._headquarters:getJobs()
	local words = count > 0 and "Jobs under way: " .. count or "No jobs under way"
	love.graphics.print(words, MARGIN, MARGIN * 2 + BUTTON_HEIGHT + LINE_HEIGHT)

	self:_drawBuilding(width)
	for index = 1, #upgrades do
		self:_drawUpgrade(index, width)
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

	if self._moveButton:contains(x, y) and self._headquarters:move() then
		self._audio:play("click")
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
