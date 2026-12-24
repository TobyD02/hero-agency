local class = require("core.class")
local Constants = require("constants")
local look = require("game.config.look")
local config = require("game.config.mission")
local calls = require("game.content.calls")
local Scene = require("core.nodes.scene")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local UiLayer = require("core.ui.ui_layer")
local PersonTable = require("game.team.person_table")
local PersonState = require("game.team.person_state")
local SquadChoice = require("game.team.squad_choice")
local SquadSuggestion = require("game.team.squad_suggestion")

--- Choosing who goes on a call's mission
---@class PickTeamScene : Scene
---@field _campaign Campaign
---@field _call Call
---@field _audio Audio
---@field _onStart fun(people: Person[])
---@field _onBack fun()
---@field _choice SquadChoice
---@field _ui UiLayer The whole screen is UI
---@field _table PersonTable
---@field _startButton Button
---@field _backButton Button
---@field _mouseX number In the UI's coordinates
---@field _mouseY number
local PickTeamScene = class(Scene)

local MARGIN = 10
local BUTTON_WIDTH = 140
local BUTTON_HEIGHT = 32
--- The buttons, then the line about the call
local TABLE_TOP = MARGIN * 3 + BUTTON_HEIGHT + 20

---@param campaign Campaign
---@param call Call
---@param audio Audio
---@param onStart fun(people: Person[]) Called with those chosen, to play the mission
---@param onBack fun() Called to leave the call for now
---@return PickTeamScene
function PickTeamScene.new(campaign, call, audio, onStart, onBack)
	local self = setmetatable(Scene.new(), PickTeamScene) --[[@as PickTeamScene]]
	self._campaign = campaign
	self._call = call
	self._audio = audio
	self._onStart = onStart
	self._onBack = onBack
	local fit = campaign:getFitPeople()
	local suggested = SquadSuggestion.suggest(fit, config.squadSize, campaign:getLastSquad(), function(person)
		return campaign:getHealthShare(person)
	end)
	self._choice = SquadChoice.new(fit, config.squadSize, suggested)
	self._ui = UiLayer.new(Constants.GAME_WIDTH, Constants.GAME_HEIGHT, look.fontSize)
	self._table = PersonTable.new(Rect.new(0, 0, 0, 0))
	self._mouseX, self._mouseY = 0, 0
	self:resize(Constants.GAME_WIDTH, Constants.GAME_HEIGHT)
	self:_list()
	return self
end

---@param self PickTeamScene
---@param width number
---@param height number
function PickTeamScene:resize(width, height)
	self._ui:resize(width, height)
	local uiWidth, uiHeight = self._ui:getSize()

	local start = Rect.new(MARGIN, MARGIN, BUTTON_WIDTH, BUTTON_HEIGHT)
	self._startButton = Button.new(start, "Start mission", look.buttonColours)
	local back = Rect.new(uiWidth - BUTTON_WIDTH - MARGIN, MARGIN, BUTTON_WIDTH, BUTTON_HEIGHT)
	self._backButton = Button.new(back, "Back", look.buttonColours)
	self._table:setBounds(Rect.new(MARGIN, TABLE_TOP, uiWidth - MARGIN * 2, uiHeight - TABLE_TOP - MARGIN))
end

--- Lists the whole team, the injured included
---@param self PickTeamScene
function PickTeamScene:_list()
	local rows = {}
	local full = self._choice:isFull()
	for index, person in ipairs(self._campaign:getPlayerPeople()) do
		local status, colour = PersonState.describe(self._campaign, person)
		local chosen = self._choice:isChosen(person.id)
		local injured = self._campaign:getInjuryLeft(person) > 0
		rows[index] = {
			person = person,
			status = status,
			statusColour = colour,
			action = chosen and "Going" or "Staying",
			marked = chosen,
			disabled = injured or (full and not chosen),
		}
	end

	self._table:setRows(rows)
end

---@param self PickTeamScene
---@return boolean
function PickTeamScene:_nobody()
	return #self._choice:getChosen() == 0
end

---@param self PickTeamScene
function PickTeamScene:draw()
	self._ui:draw(function()
		local nobody = self:_nobody()
		local overStart = self._startButton:contains(self._mouseX, self._mouseY)
		self._startButton:draw(not nobody and overStart, nobody)
		self._backButton:draw(self._backButton:contains(self._mouseX, self._mouseY))

		love.graphics.setColor(look.textColour)
		local summary = string.format(
			"%s, difficulty %d. %d of up to %d going.",
			calls[self._call.kind].name,
			self._call.difficulty,
			#self._choice:getChosen(),
			config.squadSize
		)
		love.graphics.print(summary, MARGIN, MARGIN * 2 + BUTTON_HEIGHT)
		self._table:draw(self._mouseX, self._mouseY)
	end)
end

---@param self PickTeamScene
---@param command Command
function PickTeamScene:command(command)
	if command.name ~= "confirm" then
		return
	end

	local x, y = self._ui:fromScreen(command.x, command.y)
	if self._startButton:contains(x, y) and not self:_nobody() then
		self._audio:play("click")
		self._onStart(self._choice:getChosen())
		return
	end
	if self._backButton:contains(x, y) then
		self._audio:play("click")
		self._onBack()
		return
	end

	local row = self._table:actionAt(x, y)
	if row then
		self._audio:play("click")
		self._choice:toggle(row.person.id)
		self:_list()
	elseif self._table:pageAt(x, y) then
		self._audio:play("click")
	end
end

---@param self PickTeamScene
---@param _x number
---@param y number
function PickTeamScene:wheelmoved(_x, y)
	if y ~= 0 then
		self._table:turnPage(y > 0 and -1 or 1)
	end
end

---@param self PickTeamScene
---@param x number
---@param y number
---@param _dx number
---@param _dy number
function PickTeamScene:mousemoved(x, y, _dx, _dy)
	self._mouseX, self._mouseY = self._ui:fromScreen(x, y)
end

return PickTeamScene
