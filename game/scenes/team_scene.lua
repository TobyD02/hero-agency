local class = require("core.class")
local Constants = require("constants")
local look = require("game.config.look")
local teamConfig = require("game.config.team")
local Scene = require("core.nodes.scene")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local UiLayer = require("core.ui.ui_layer")
local PersonTable = require("game.team.person_table")
local PersonState = require("game.team.person_state")

---@alias TeamTab "team"|"hire"

--- Who is on the team and who is for hire
---@class TeamScene : Scene
---@field _campaign Campaign
---@field _roster Roster
---@field _audio Audio
---@field _onBack fun()
---@field _onGrow fun(person: Person)
---@field _ui UiLayer The whole screen is UI
---@field _table PersonTable
---@field _tab TeamTab
---@field _tabButtons table<TeamTab, Button>
---@field _backButton Button
---@field _dismissing integer? Who has had Dismiss pressed once
---@field _mouseX number In the UI's coordinates
---@field _mouseY number
local TeamScene = class(Scene)

local MARGIN = 10
local BUTTON_WIDTH = 120
local BUTTON_HEIGHT = 32
local LINE_HEIGHT = 20
--- The buttons, then the line about money and the one about places on the team
local TABLE_TOP = MARGIN * 3 + BUTTON_HEIGHT + LINE_HEIGHT * 2

---@param campaign Campaign
---@param audio Audio
---@param onBack fun()
---@param onGrow fun(person: Person) Called to see a team member's growth
---@return TeamScene
function TeamScene.new(campaign, audio, onBack, onGrow)
	local self = setmetatable(Scene.new(), TeamScene) --[[@as TeamScene]]
	self._campaign = campaign
	self._roster = campaign:getRoster()
	self._audio = audio
	self._onBack = onBack
	self._onGrow = onGrow
	self._ui = UiLayer.new(Constants.GAME_WIDTH, Constants.GAME_HEIGHT, look.fontSize)
	self._table = PersonTable.new(Rect.new(0, 0, 0, 0))
	self._tab = "team"
	self._mouseX, self._mouseY = 0, 0
	self:resize(Constants.GAME_WIDTH, Constants.GAME_HEIGHT)
	self:_list()
	return self
end

---@param self TeamScene
---@param width number
---@param height number
function TeamScene:resize(width, height)
	self._ui:resize(width, height)
	local uiWidth, uiHeight = self._ui:getSize()

	---@param place integer From 0, from the left
	---@param label string
	---@return Button
	local function button(place, label)
		local left = MARGIN + place * (BUTTON_WIDTH + MARGIN)
		return Button.new(Rect.new(left, MARGIN, BUTTON_WIDTH, BUTTON_HEIGHT), label, look.buttonColours)
	end
	self._tabButtons = { team = button(0, "Your team"), hire = button(1, "For hire") }
	local back = Rect.new(uiWidth - BUTTON_WIDTH - MARGIN, MARGIN, BUTTON_WIDTH, BUTTON_HEIGHT)
	self._backButton = Button.new(back, "Back", look.buttonColours)
	self._table:setBounds(Rect.new(MARGIN, TABLE_TOP, uiWidth - MARGIN * 2, uiHeight - TABLE_TOP - MARGIN))
end

--- Fills the table for the tab shown
---@param self TeamScene
function TeamScene:_list()
	local rows = {}
	if self._tab == "team" then
		for index, person in ipairs(self._roster:getTeam()) do
			local status, colour = PersonState.describe(self._campaign, person)
			local action = self._dismissing == person.id and "Sure?" or "Dismiss"
			rows[index] = {
				person = person,
				status = status,
				statusColour = colour,
				action = action,
				extra = (person.unspentPoints > 0 or #person.offers > 0) and "Level up" or "View",
				disabled = not self._roster:canDismiss(person.id),
			}
		end
	else
		local barred = self:_hiringProblem() ~= nil
		for index, person in ipairs(self._roster:getCandidates()) do
			rows[index] = { person = person, status = "for hire", action = "Hire", disabled = barred }
		end
	end

	self._table:setRows(rows)
end

--- Why nobody can be hired now, or nil if someone can
---@param self TeamScene
---@return string?
function TeamScene:_hiringProblem()
	if not self._roster:hasRoom() then
		return "no room until the Quarters are upgraded"
	end
	if not self._roster:canAffordToHire() then
		return "not enough money to hire"
	end
end

--- How full the team is, and why hiring is off if it is
---@param self TeamScene
---@param top number
function TeamScene:_drawPlaces(top)
	local places = string.format("Places taken %d of %d", #self._roster:getTeam(), self._roster:getMostHeroes())
	local problem = self:_hiringProblem()
	if problem then
		love.graphics.setColor(look.dangerColour)
		places = places .. ": " .. problem
	end
	love.graphics.print(places, MARGIN, top)
end

---@param self TeamScene
function TeamScene:draw()
	self._ui:draw(function()
		for tab, button in pairs(self._tabButtons) do
			button:draw(tab == self._tab or button:contains(self._mouseX, self._mouseY))
		end
		self._backButton:draw(self._backButton:contains(self._mouseX, self._mouseY))

		love.graphics.setColor(look.textColour)
		local money = string.format(
			"Money %d    Wages %d a day    Hiring costs %d, and %d a day in wages",
			self._campaign:getStandings():getMoney(),
			self._roster:getWageBill(),
			teamConfig.hiringCost,
			teamConfig.dailyWage
		)
		love.graphics.print(money, MARGIN, MARGIN * 2 + BUTTON_HEIGHT)
		if self._tab == "hire" then
			self:_drawPlaces(MARGIN * 2 + BUTTON_HEIGHT + LINE_HEIGHT)
		end
		self._table:draw(self._mouseX, self._mouseY)
	end)
end

---@param self TeamScene
---@param x number In the UI's coordinates
---@param y number
function TeamScene:_press(x, y)
	if self._backButton:contains(x, y) then
		self._audio:play("click")
		self._onBack()
		return
	end

	for tab, button in pairs(self._tabButtons) do
		if button:contains(x, y) then
			self._audio:play("click")
			self._tab = tab
			self._dismissing = nil
			self:_list()
			return
		end
	end

	local grown = self._table:extraAt(x, y)
	if grown then
		self._audio:play("click")
		self._onGrow(grown.person)
		return
	end

	local row = self._table:actionAt(x, y)
	local asked = self._dismissing
	self._dismissing = nil
	if row and self._tab == "hire" then
		self._audio:play("click")
		self._roster:hire(row.person.id)
	elseif row then
		self._audio:play("click")
		-- Dismissing takes a second press
		if asked == row.person.id then
			self._roster:dismiss(row.person.id)
		else
			self._dismissing = row.person.id
		end
	elseif self._table:pageAt(x, y) then
		self._audio:play("click")
	end
	self:_list()
end

---@param self TeamScene
---@param command Command
function TeamScene:command(command)
	if command.name == "confirm" then
		self:_press(self._ui:fromScreen(command.x, command.y))
	end
end

---@param self TeamScene
---@param _x number
---@param y number
function TeamScene:wheelmoved(_x, y)
	if y ~= 0 then
		self._table:turnPage(y > 0 and -1 or 1)
	end
end

---@param self TeamScene
---@param x number
---@param y number
---@param _dx number
---@param _dy number
function TeamScene:mousemoved(x, y, _dx, _dy)
	self._mouseX, self._mouseY = self._ui:fromScreen(x, y)
end

return TeamScene
