local class = require("core.class")
local Controls = require("game.incident.controls")
local Scene = require("core.nodes.scene")
local Constants = require("constants")
local GameLog = require("game.incident.game_log")
local GameLogPanel = require("game.incident.game_log_panel")
local HitEffects = require("game.incident.hit_effects")
local look = require("game.config.look")
local Incident = require("game.incident.incident")
local IncidentSounds = require("game.incident.incident_sounds")
local IncidentView = require("game.incident.incident_view")
local Layout = require("game.incident.layout")
local Generator = require("game.incident.generator")
local roomSet = require("game.incident.room_set")
local Vec2 = require("core.math.vec2")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local Camera = require("core.nodes.camera")
local UiLayer = require("core.ui.ui_layer")
local Scorer = require("game.scorer")

---@class IncidentScene : Scene
---@field _stopType MissionStopType
---@field _layoutRandom RandomInteger What the layout is generated with
---@field _size MissionSize
---@field _squad Squad
---@field _audio Audio
---@field _sounds IncidentSounds
---@field _onFinished fun(outcome: IncidentOutcome, events: IncidentEvent[])
---@field _continueButton Button Shown once the incident is decided
---@field _centreButton Button Returns the camera to the selected heroes. Hidden once the incident is decided.
---@field _mouseX number
---@field _mouseY number
---@field _input Input
---@field _incident Incident
---@field _controls Controls Hidden once the incident is decided
---@field _view IncidentView
---@field _gameLog GameLog
---@field _effects HitEffects
---@field _camera Camera
---@field _ui UiLayer Its coordinates are used for the priority bar, the buttons and the text
local IncidentScene = class(Scene)

local BUTTON_WIDTH = 160
local BUTTON_HEIGHT = 48
local BUTTON_GAP = 24
local CENTRE_WIDTH = 110
local CENTRE_HEIGHT = 40
--- From the window's right and bottom edges, in line with the priority bar
local CENTRE_GAP = 16
local TITLE_TOP = 20
local STATUS_TOP = 34
local TIME_LEFT_TOP = 48
local HELP_MARGIN = 8
local HERO_LABEL_WIDTH = 128
local FLOATING_WIDTH = 80
--- How far above a character's middle words start, in the world, to clear their health bar
local FLOATING_RAISE = 36
local SHADOW_COLOUR = { 0, 0, 0 }
--- Between the game log and the help under it
local LOG_GAP = 8
--- The camera's scale is a multiple of this, so that a pixel of the sprites, drawn at twice their
--- size, always covers a whole number of pixels
local ZOOM_STEP = 0.5
--- How far the arrow keys pan each second, in the world
local PAN_SPEED = 600
---@type table<IncidentOutcome, string>
local OUTCOME_TEXT = { won = "Victory", lost = "Defeat" }
---@type HelpEntry[][]
local HELP = {
	{ { command = "select", text = "select, move, attack or save" } },
	{ { command = "drag_select", text = "select several" }, { command = "toggle_select", text = "add or remove" } },
	{
		{ command = "pause", text = "pause" },
		{ command = "slow", text = "slow" },
	},
	{ { command = "pan", text = "pan" } },
	{ { command = "zoom_in", text = "zoom in" }, { command = "zoom_out", text = "zoom out" } },
	{
		{ command = "select_all", text = "select all or none" },
		{ command = "fullscreen", text = "fullscreen" },
		{ command = "mute", text = "mute" },
	},
}

---@param stopType MissionStopType
---@param layoutRandom RandomInteger Seeded for this stop
---@param size MissionSize
---@param squad Squad
---@param audio Audio
---@param onFinished fun(outcome: IncidentOutcome, events: IncidentEvent[]) Called once the squad's health is stored
---@return IncidentScene
function IncidentScene.new(stopType, layoutRandom, size, squad, audio, onFinished)
	local self = setmetatable(Scene.new(), IncidentScene) --[[@as IncidentScene]]
	self._stopType = stopType
	self._layoutRandom = layoutRandom
	self._size = size
	self._squad = squad
	self._audio = audio
	self._onFinished = onFinished

	self._camera = Camera.new(Constants.GAME_WIDTH, Constants.GAME_HEIGHT, ZOOM_STEP)
	self._ui = UiLayer.new(Constants.GAME_WIDTH, Constants.GAME_HEIGHT, look.fontSize)
	self:resize(Constants.GAME_WIDTH, Constants.GAME_HEIGHT)
	self._mouseX, self._mouseY = 0, 0

	return self
end

---@param input Input
function IncidentScene:onEnter(input)
	self._input = input
	local generated = Generator.generate(self._stopType, roomSet, self._size, self._layoutRandom)
	self._incident = Incident.new(Layout.new(generated.rows, generated.cells), self._squad, self._stopType, generated.rescueTime)
	self._view = IncidentView.new(self._incident, self._squad)
	local uiWidth, uiHeight = self._ui:getSize()
	self._controls = Controls.new(self._incident, uiWidth, uiHeight, self._view:getPortraits())
	self._sounds = IncidentSounds.new(self._incident, self._audio)
	self._gameLog = GameLog.new()
	self._effects = HitEffects.new()
	-- A rescue's time limit should not run while the player is still looking around
	if self._stopType == "rescue" then
		self._incident:togglePause()
	end

	local bounds = self._view:getBounds()
	self._camera:setLimits(bounds)
	local _, _, width, height = bounds:getValues()
	if width > Constants.GAME_WIDTH or height > Constants.GAME_HEIGHT then
		self:_centreOnSelected()
	end
end

---@param self IncidentScene
function IncidentScene:_centreOnSelected()
	local centre = self._incident:getSelectedCentre()
	if centre then
		self._camera:centreOn(self._view:toWorld(centre))
	end
end

--- Pans while the keys for it are held, paused or not
---@param self IncidentScene
---@param dt number
function IncidentScene:_panByKeys(dt)
	local input = self._input
	local x = (input:isHeld("pan_right") and 1 or 0) - (input:isHeld("pan_left") and 1 or 0)
	local y = (input:isHeld("pan_down") and 1 or 0) - (input:isHeld("pan_up") and 1 or 0)
	self._camera:pan(x * PAN_SPEED * dt, y * PAN_SPEED * dt)
end

---@param self IncidentScene
---@param width number
---@param height number
function IncidentScene:resize(width, height)
	self._camera:resize(width, height)
	self._ui:resize(width, height)

	local uiWidth, uiHeight = self._ui:getSize()
	-- There is no incident until the scene is entered
	if self._incident then
		self._controls = Controls.new(self._incident, uiWidth, uiHeight, self._view:getPortraits())
	end
	local bounds = Rect.new((uiWidth - BUTTON_WIDTH) / 2, uiHeight - BUTTON_HEIGHT - BUTTON_GAP, BUTTON_WIDTH, BUTTON_HEIGHT)
	self._continueButton = Button.new(bounds, "Continue", look.buttonColours)
	local centreLeft, centreTop = uiWidth - CENTRE_WIDTH - CENTRE_GAP, uiHeight - CENTRE_HEIGHT - CENTRE_GAP
	local centreBounds = Rect.new(centreLeft, centreTop, CENTRE_WIDTH, CENTRE_HEIGHT)
	self._centreButton = Button.new(centreBounds, "Centre", look.buttonColours)
end

--- A window position in tiles
---@param self IncidentScene
---@param x number
---@param y number
---@return number
---@return number
function IncidentScene:_toTiles(x, y)
	return self._view:toTiles(self._camera:toWorld(x, y))
end

---@param self IncidentScene
function IncidentScene:draw()
	self._camera:draw(function()
		self._view:draw(self._effects, self._camera:getScale())
	end)
	self._ui:draw(function()
		self:_drawUi()
	end)
end

---@param self IncidentScene
function IncidentScene:_drawUi()
	local width, height = self._ui:getSize()
	local mouseX, mouseY = self._ui:fromScreen(self._mouseX, self._mouseY)

	love.graphics.setColor(look.highlightColour)
	-- Zoomed out, heroes on neighbouring tiles are too close for their names to be read
	local labels = self._camera:getScale() >= 1 and self._view:getHeroLabels() or {}
	for _, label in ipairs(labels) do
		local x, y = self._ui:fromScreen(self._camera:toScreen(label.x, label.y))
		love.graphics.printf(label.text, x - HERO_LABEL_WIDTH / 2, y, HERO_LABEL_WIDTH, "center")
	end

	for _, floating in ipairs(self._effects:getFloating()) do
		local worldX, worldY = self._view:toWorld(floating.position)
		local x, y = self._ui:fromScreen(self._camera:toScreen(worldX, worldY - FLOATING_RAISE))
		local left, top = x - FLOATING_WIDTH / 2, y - floating.rise
		-- A shadow keeps it readable over the floor and sprites
		love.graphics.setColor(SHADOW_COLOUR)
		love.graphics.printf(floating.text, left + 1, top + 1, FLOATING_WIDTH, "center")
		love.graphics.setColor(floating.colour)
		love.graphics.printf(floating.text, left, top, FLOATING_WIDTH, "center")
	end
	love.graphics.setColor(look.highlightColour)

	local fromX, fromY, toX, toY = self._input:getDrag("drag_select")
	if fromX and fromY and toX and toY then
		fromX, fromY = self._ui:fromScreen(fromX, fromY)
		toX, toY = self._ui:fromScreen(toX, toY)
		local left, top = math.min(fromX, toX), math.min(fromY, toY)
		love.graphics.rectangle("line", left, top, math.abs(toX - fromX), math.abs(toY - fromY))
	end

	local outcome = self._incident:getOutcome()
	if outcome then
		self._continueButton:draw(self._continueButton:contains(mouseX, mouseY))
	else
		local keys = {
			fight = self._input:nameOf("fight"),
			support = self._input:nameOf("support"),
			objective = self._input:nameOf("objective"),
		}
		self._controls:draw(keys, mouseX, mouseY)

		local key = self._input:nameOf("centre")
		local disabled = not self._incident:getSelectedCentre()
		self._centreButton:setLabel(key and key .. ": Centre" or "Centre")
		self._centreButton:draw(not disabled and self._centreButton:contains(mouseX, mouseY), disabled)
	end

	love.graphics.setColor(look.textColour)
	love.graphics.printf("Incident: " .. self._stopType, 0, TITLE_TOP, width, "center")

	local time = self._incident:isPaused() and "Paused" or self._incident:isSlowed() and "Slow" or ""
	local status = outcome and OUTCOME_TEXT[outcome] or time
	local saved, total = self._incident:getRescueResult()
	if saved and total then
		status = status .. " - " .. Scorer.rate(saved, total).label .. " (" .. saved .. " of " .. total .. " saved)"
	end
	love.graphics.printf(status, 0, STATUS_TOP, width, "center")
	local timeLeft = self._incident:getTimeLeft()
	if timeLeft then
		love.graphics.printf("Time left: " .. math.ceil(timeLeft), 0, TIME_LEFT_TOP, width, "center")
	end

	local helpHeight = #HELP * love.graphics.getFont():getHeight()
	local helpTop = height - helpHeight - HELP_MARGIN
	love.graphics.print(self._input:describe(HELP), HELP_MARGIN, helpTop)
	GameLogPanel.draw(self._gameLog:getLines(), HELP_MARGIN, helpTop - LOG_GAP)
end

--- Whether a window position is on a control, so that a click there is not one on the world
---@param self IncidentScene
---@param x number
---@param y number
---@return boolean
function IncidentScene:_onControls(x, y)
	local uiX, uiY = self._ui:fromScreen(x, y)
	return self._controls:covers(uiX, uiY) or self._centreButton:contains(uiX, uiY)
end

--- A click uses a control, selects or gives an order
---@param self IncidentScene
---@param x number
---@param y number
---@param add boolean? Whether a click on a hero's panel adds them to the selection
function IncidentScene:_click(x, y, add)
	if self._incident:getOutcome() then
		return
	end

	if self:_onControls(x, y) then
		local uiX, uiY = self._ui:fromScreen(x, y)
		if self._controls:click(uiX, uiY, add) then
			self._audio:play("click")
		elseif self._centreButton:contains(uiX, uiY) then
			self._audio:play("click")
			self:_centreOnSelected()
		end
		return
	end

	local tileX, tileY = self:_toTiles(x, y)
	local hero = self._incident:heroAt(tileX, tileY)
	local villain = self._incident:villainAt(tileX, tileY)
	local civilian = self._incident:civilianAt(tileX, tileY)

	if hero then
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
	local hero = self._incident:heroAt(self:_toTiles(x, y))
	if not hero or self:_onControls(x, y) then
		self:_click(x, y, true)
		return
	end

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
		local fromX, fromY = self:_toTiles(command.fromX, command.fromY)
		self._incident:selectWithin(fromX, fromY, self:_toTiles(command.x, command.y))
	elseif name == "pause" then
		self._incident:togglePause()
	elseif name == "slow" then
		self._incident:toggleSlow()
	elseif name == "centre" then
		self:_centreOnSelected()
	elseif name == "zoom_in" then
		self._camera:zoom(1)
	elseif name == "zoom_out" then
		self._camera:zoom(-1)
	elseif name == "select_all" then
		self._incident:toggleSelectAll()
	elseif name == "fight" or name == "support" or name == "objective" then
		if not self._incident:getOutcome() then
			self._incident:setPriority(name --[[@as UnitPriority]])
		end
	elseif name == "confirm" then
		local outcome = self._incident:getOutcome()
		if outcome and self._continueButton:contains(self._ui:fromScreen(command.x, command.y)) then
			self._audio:play("click")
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

	-- The world follows the pointer
	local dragX, dragY = self._input:takeDrag("pan")
	if dragX and dragY then
		local scale = self._camera:getScale()
		self._camera:pan(-dragX / scale, -dragY / scale)
	end
end

---@param dt number
function IncidentScene:update(dt)
	self:_panByKeys(dt)
	self._incident:update(dt)

	-- Goes by the incident's time, so that pausing holds what is on screen
	local scaled = dt * self._incident:getTimeScale()
	local events = self._incident:takeCombatEvents()
	self._gameLog:update(scaled, events)
	self._effects:update(scaled, events)
	self._sounds:update()
end

return IncidentScene
