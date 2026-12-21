local class = require("core.class")
local ActionMenu = require("game.incident.action_menu")
local Scene = require("core.nodes.scene")
local Constants = require("constants")
local look = require("game.config.look")
local Incident = require("game.incident.incident")
local IncidentView = require("game.incident.incident_view")
local Layout = require("game.incident.layout")
local warehouse = require("game.incident.layouts.warehouse")
local Vec2 = require("core.math.vec2")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local Scorer = require("game.scorer")

---@class IncidentScene : Scene
---@field _stopType MissionStopType
---@field _squad Squad
---@field _onFinished fun(outcome: IncidentOutcome, events: IncidentEvent[])
---@field _continueButton Button Shown once the incident is decided
---@field _mouseX number
---@field _mouseY number
---@field _input Input
---@field _incident Incident
---@field _menu ActionMenu? Open after clicking a hero who is already selected
---@field _view IncidentView
local IncidentScene = class(Scene)

local BUTTON_WIDTH = 160
local BUTTON_HEIGHT = 48
local BUTTON_GAP = 24
local TITLE_TOP = 24
local STATUS_TOP = 48
local TIME_LEFT_TOP = 72
---@type table<IncidentOutcome, string>
local OUTCOME_TEXT = { won = "Victory", lost = "Defeat" }
---@type HelpEntry[][]
local HELP = {
	{ { command = "select", text = "select, move, attack or save" } },
	{ { command = "select", suffix = "a selected hero", text = "actions" } },
	{ { command = "drag_select", text = "select several" } },
	{ { command = "toggle_select", text = "add or remove" } },
	{
		{ command = "pause", text = "pause" },
		{ command = "slow", text = "slow" },
		{ command = "cancel", text = "deselect" },
		{ command = "fullscreen", text = "fullscreen" },
	},
}

---@param stopType MissionStopType
---@param squad Squad
---@param onFinished fun(outcome: IncidentOutcome, events: IncidentEvent[]) Called once the squad's health is stored
---@return IncidentScene
function IncidentScene.new(stopType, squad, onFinished)
	local self = setmetatable(Scene.new(), IncidentScene) --[[@as IncidentScene]]
	self._stopType = stopType
	self._squad = squad
	self._onFinished = onFinished

	local left = (Constants.GAME_WIDTH - BUTTON_WIDTH) / 2
	local top = Constants.GAME_HEIGHT - BUTTON_HEIGHT - BUTTON_GAP
	self._continueButton = Button.new(Rect.new(left, top, BUTTON_WIDTH, BUTTON_HEIGHT), "Continue", look.buttonColours)
	self._mouseX, self._mouseY = 0, 0

	return self
end

---@param input Input
function IncidentScene:onEnter(input)
	self._input = input
	self._incident = Incident.new(Layout.new(warehouse), self._squad, self._stopType)
	self._view = IncidentView.new(self._incident)
end

function IncidentScene:draw()
	self._view:draw()

	local fromX, fromY, toX, toY = self._input:getDrag("drag_select")
	if fromX and fromY and toX and toY then
		love.graphics.setColor(look.highlightColour)
		local left, top = math.min(fromX, toX), math.min(fromY, toY)
		love.graphics.rectangle("line", left, top, math.abs(toX - fromX), math.abs(toY - fromY))
	end

	local outcome = self._incident:getOutcome()
	if self._menu and not outcome then
		self._menu:draw(self._mouseX, self._mouseY)
	end
	if outcome then
		self._continueButton:draw(self._continueButton:contains(self._mouseX, self._mouseY))
	end

	love.graphics.setColor(look.textColour)
	love.graphics.printf("Incident: " .. self._stopType, 0, TITLE_TOP, Constants.GAME_WIDTH, "center")

	local time = self._incident:isPaused() and "Paused" or self._incident:isSlowed() and "Slow" or ""
	local status = outcome and OUTCOME_TEXT[outcome] or time
	local saved, total = self._incident:getRescueResult()
	if saved and total then
		status = status .. " - " .. Scorer.rate(saved, total).label .. " (" .. saved .. " of " .. total .. " saved)"
	end
	love.graphics.printf(status, 0, STATUS_TOP, Constants.GAME_WIDTH, "center")
	local timeLeft = self._incident:getTimeLeft()
	if timeLeft then
		local clock = "Time left: " .. math.ceil(timeLeft)
		love.graphics.printf(clock, 0, TIME_LEFT_TOP, Constants.GAME_WIDTH, "center")
	end

	love.graphics.print(self._input:describe(HELP), BUTTON_GAP, Constants.GAME_HEIGHT - BUTTON_HEIGHT - BUTTON_GAP)
end

--- A click selects, opens the action menu or gives an order. While the menu is open a click only
--- picks from it or closes it.
---@param self IncidentScene
---@param x number
---@param y number
function IncidentScene:_click(x, y)
	if self._incident:getOutcome() then
		return
	end

	local menu = self._menu
	self._menu = nil

	if menu then
		local action = menu:actionAt(x, y)
		if action then
			self._incident:setAction(action)
		end
		return
	end

	local tileX, tileY = self._view:toTiles(x, y)
	local hero = self._incident:heroAt(tileX, tileY)
	local villain = self._incident:villainAt(tileX, tileY)
	local civilian = self._incident:civilianAt(tileX, tileY)

	if hero and self._incident:isSelected(hero) then
		local heroX, heroY = self._view:toScreen(hero:getPosition())
		self._menu = ActionMenu.new(heroX, heroY, hero:getAction())
	elseif hero then
		self._incident:select(hero)
	elseif villain then
		self._incident:orderAttack(villain)
	elseif civilian then
		self._incident:orderSave(civilian)
	else
		self._incident:orderMove(Vec2.new(math.floor(tileX + 0.5), math.floor(tileY + 0.5)))
	end
end

--- Adds or removes the hero at the point. Anywhere else it is a click.
---@param self IncidentScene
---@param x number
---@param y number
function IncidentScene:_toggleSelect(x, y)
	local hero = self._incident:heroAt(self._view:toTiles(x, y))
	if not hero then
		self:_click(x, y)
		return
	end

	self._menu = nil
	self._incident:toggleSelected(hero)
end

---@param self IncidentScene
---@param command Command
function IncidentScene:command(command)
	local name = command.name

	if name == "select" then
		self:_click(command.x, command.y)
	elseif name == "toggle_select" then
		self:_toggleSelect(command.x, command.y)
	elseif name == "drag_select" then
		self._menu = nil
		local fromX, fromY = self._view:toTiles(command.fromX, command.fromY)
		self._incident:selectWithin(fromX, fromY, self._view:toTiles(command.x, command.y))
	elseif name == "pause" then
		self._incident:togglePause()
	elseif name == "slow" then
		self._incident:toggleSlow()
	elseif name == "cancel" then
		self._menu = nil
		self._incident:clearSelection()
	elseif name == "confirm" then
		local outcome = self._incident:getOutcome()
		if outcome and self._continueButton:contains(command.x, command.y) then
			self._incident:storeHealth()
			self._onFinished(outcome, self._incident:getEvents())
		end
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
