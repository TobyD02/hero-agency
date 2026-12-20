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

---@class IncidentScene : Scene
---@field _stopType MissionStopType
---@field _squad Squad
---@field _onFinished fun(outcome: IncidentOutcome)
---@field _continueButton Button Shown once the incident is decided
---@field _mouseX number
---@field _mouseY number
---@field _pressX number? Where the left button went down, while it is held
---@field _pressY number?
---@field _incident Incident
---@field _menu ActionMenu? Open after clicking a hero who is already selected
---@field _view IncidentView
local IncidentScene = class(Scene)

local BUTTON_WIDTH = 160
local BUTTON_HEIGHT = 48
local BUTTON_GAP = 24
local TITLE_TOP = 24
local STATUS_TOP = 48
--- Pixels the mouse must travel for a press to be a drag rather than a click
local DRAG_DISTANCE = 6

---@type table<IncidentOutcome, string>
local OUTCOME_TEXT = { won = "Victory", lost = "Defeat" }

--- Whether the mouse has moved far enough from where it was pressed
---@param pressX number
---@param pressY number
---@param x number
---@param y number
---@return boolean
local function isDrag(pressX, pressY, x, y)
	return math.abs(x - pressX) > DRAG_DISTANCE or math.abs(y - pressY) > DRAG_DISTANCE
end

---@param stopType MissionStopType
---@param squad Squad
---@param onFinished fun(outcome: IncidentOutcome) Called once the squad's health is stored
---@return IncidentScene
function IncidentScene.new(stopType, squad, onFinished)
	local self = setmetatable(Scene.new(), IncidentScene) --[[@as IncidentScene]]
	self._stopType = stopType
	self._squad = squad
	self._onFinished = onFinished

	local left = (Constants.WINDOW_WIDTH - BUTTON_WIDTH) / 2
	local top = Constants.WINDOW_HEIGHT - BUTTON_HEIGHT - BUTTON_GAP
	self._continueButton = Button.new(Rect.new(left, top, BUTTON_WIDTH, BUTTON_HEIGHT), "Continue", look.buttonColours)
	self._mouseX, self._mouseY = 0, 0

	return self
end

function IncidentScene:onEnter()
	self._incident = Incident.new(Layout.new(warehouse), self._squad)
	self._view = IncidentView.new(self._incident)
end

function IncidentScene:draw()
	self._view:draw()

	local pressX, pressY = self._pressX, self._pressY
	local mouseX, mouseY = self._mouseX, self._mouseY
	if pressX and pressY and isDrag(pressX, pressY, mouseX, mouseY) then
		love.graphics.setColor(look.highlightColour)
		local left, top = math.min(pressX, mouseX), math.min(pressY, mouseY)
		love.graphics.rectangle("line", left, top, math.abs(mouseX - pressX), math.abs(mouseY - pressY))
	end

	local outcome = self._incident:getOutcome()
	if self._menu and not outcome then
		self._menu:draw(self._mouseX, self._mouseY)
	end
	if outcome then
		self._continueButton:draw(self._continueButton:contains(self._mouseX, self._mouseY))
	end

	love.graphics.setColor(look.textColour)
	love.graphics.printf("Incident: " .. self._stopType, 0, TITLE_TOP, Constants.WINDOW_WIDTH, "center")

	local time = self._incident:isPaused() and "Paused" or self._incident:isSlowed() and "Slow" or ""
	love.graphics.printf(outcome and OUTCOME_TEXT[outcome] or time, 0, STATUS_TOP, Constants.WINDOW_WIDTH, "center")
	love.graphics.print("Click: select, move or attack\nClick a selected hero: actions\nDrag: select several\nShift click: add or remove\nSpace: pause   S: slow   Esc: deselect", BUTTON_GAP, Constants.WINDOW_HEIGHT - BUTTON_HEIGHT - BUTTON_GAP)
end

---@param self IncidentScene
---@param x number
---@param y number
---@param button number
function IncidentScene:mousepressed(x, y, button)
	if button ~= 1 then
		return
	end

	local outcome = self._incident:getOutcome()
	if outcome then
		if self._continueButton:contains(x, y) then
			self._incident:storeHealth()
			self._onFinished(outcome)
		end
		return
	end

	self._pressX, self._pressY = x, y
	self._mouseX, self._mouseY = x, y
end

--- A drag selects heroes, and a click selects, opens the action menu or gives an order. A shift
--- click adds or removes one hero. While the menu is open a click only picks from it or closes it.
---@param self IncidentScene
---@param x number
---@param y number
---@param button number
function IncidentScene:mousereleased(x, y, button)
	local pressX, pressY = self._pressX, self._pressY
	if button ~= 1 or not pressX or not pressY then
		return
	end
	self._pressX, self._pressY = nil, nil

	local menu = self._menu
	self._menu = nil

	local tileX, tileY = self._view:toTiles(x, y)

	if isDrag(pressX, pressY, x, y) then
		local fromX, fromY = self._view:toTiles(pressX, pressY)
		self._incident:selectWithin(fromX, fromY, tileX, tileY)
		return
	end

	local hero = self._incident:heroAt(tileX, tileY)

	if hero and love.keyboard.isDown("lshift", "rshift") then
		self._incident:toggleSelected(hero)
		return
	end

	if menu then
		local action = menu:actionAt(x, y)
		if action then
			self._incident:setAction(action)
		end
		return
	end

	local villain = self._incident:villainAt(tileX, tileY)

	if hero and self._incident:isSelected(hero) then
		local heroX, heroY = self._view:toScreen(hero:getPosition())
		self._menu = ActionMenu.new(heroX, heroY, hero:getAction())
	elseif hero then
		self._incident:select(hero)
	elseif villain then
		self._incident:orderAttack(villain)
	else
		self._incident:orderMove(Vec2.new(math.floor(tileX + 0.5), math.floor(tileY + 0.5)))
	end
end

---@param self IncidentScene
---@param key string
function IncidentScene:keypressed(key)
	if key == "space" then
		self._incident:togglePause()
	elseif key == "escape" then
		self._menu = nil
		self._incident:clearSelection()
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
