local class = require("core.class")
local Constants = require("constants")
local look = require("game.config.look")
local config = require("game.config.agency")
local Scene = require("core.nodes.scene")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local UiLayer = require("core.ui.ui_layer")
local ClockBar = require("game.agency.clock_bar")
local MapPanel = require("game.agency.map_panel")
local ManagementPanel = require("game.agency.management_panel")
local StandingsPanel = require("game.agency.standings_panel")
local CallDetails = require("game.agency.call_details")

--- The agency at work: the clock, the map with its calls, and the panels for running the agency
---@class AgencyScene : Scene
---@field _campaign Campaign
---@field _agency Agency
---@field _world Standings
---@field _onHopeLost fun()
---@field _audio Audio
---@field _onAnswer fun(callId: integer)
---@field _ui UiLayer
---@field _clockBar ClockBar
---@field _map MapPanel
---@field _standings StandingsPanel
---@field _management ManagementPanel
---@field _onManage fun(screen: ManagementScreen)
---@field _answerButton Button Shown in the selected call's details
---@field _selectedId integer?
---@field _hoveredId integer?
---@field _lastSpeed number What the pause key goes back to
---@field _mouseX number In the UI's coordinates
---@field _mouseY number
local AgencyScene = class(Scene)

local MARGIN = 10
local CLOCK_BAR_HEIGHT = 40
--- The shares of the space below the clock that the left column and the map take
local LEFT_COLUMN_SHARE = 0.64
local MAP_SHARE = 0.66

---@param campaign Campaign
---@param audio Audio
---@param onAnswer fun(callId: integer) Called to answer a call
---@param onHopeLost fun() Called once ignored calls have left no Hope
---@param onManage fun(screen: ManagementScreen) Called to see the team or the headquarters
---@return AgencyScene
function AgencyScene.new(campaign, audio, onAnswer, onHopeLost, onManage)
	local self = setmetatable(Scene.new(), AgencyScene) --[[@as AgencyScene]]
	self._campaign = campaign
	self._agency = campaign:getAgency()
	self._world = campaign:getStandings()
	self._onHopeLost = onHopeLost
	self._onManage = onManage
	self._audio = audio
	self._onAnswer = onAnswer
	self._ui = UiLayer.new(Constants.GAME_WIDTH, Constants.GAME_HEIGHT, look.fontSize)
	self._lastSpeed = config.speeds[1]
	self._mouseX, self._mouseY = 0, 0

	local nowhere = Rect.new(0, 0, 0, 0)
	self._clockBar = ClockBar.new(nowhere, config.speeds, config.startHour)
	self._map = MapPanel.new(campaign:getArea(), nowhere)
	self._standings = StandingsPanel.new(nowhere, campaign)
	self._management = ManagementPanel.new(nowhere, campaign:getRoster(), campaign:getHeadquarters())
	self._answerButton = Button.new(nowhere, "Answer", look.buttonColours)
	self:resize(Constants.GAME_WIDTH, Constants.GAME_HEIGHT)
	return self
end

--- A scene left with the clock running would carry on in the background of the next
---@param self AgencyScene
function AgencyScene:onExit()
	self._agency:setSpeed(0)
end

---@param self AgencyScene
---@param width number
---@param height number
function AgencyScene:resize(width, height)
	self._ui:resize(width, height)
	local uiWidth, uiHeight = self._ui:getSize()

	self._clockBar:setBounds(Rect.new(0, 0, uiWidth, CLOCK_BAR_HEIGHT))

	local top = CLOCK_BAR_HEIGHT + MARGIN
	local bodyHeight = uiHeight - top - MARGIN
	local leftWidth = (uiWidth - MARGIN * 3) * LEFT_COLUMN_SHARE
	local mapHeight = (bodyHeight - MARGIN) * MAP_SHARE
	self._map:setBounds(Rect.new(MARGIN, top, leftWidth, mapHeight))
	self._standings:setBounds(
		Rect.new(MARGIN, top + mapHeight + MARGIN, leftWidth, bodyHeight - mapHeight - MARGIN)
	)

	local rightLeft = MARGIN * 2 + leftWidth
	self._management:setBounds(Rect.new(rightLeft, top, uiWidth - rightLeft - MARGIN, bodyHeight))
	self._answerButton = Button.new(CallDetails.answerBounds(self._map:getBounds()), "Answer", look.buttonColours)
end

---@param self AgencyScene
---@param dt number
function AgencyScene:update(dt)
	self._agency:update(dt)
	if self._world:isHopeLost() then
		self._onHopeLost()
		return
	end
	if self._selectedId and not self._agency:getCall(self._selectedId) then
		self._selectedId = nil
	end
end

---@param self AgencyScene
function AgencyScene:draw()
	self._ui:draw(function()
		self:_drawUi()
	end)
end

---@param self AgencyScene
function AgencyScene:_drawUi()
	local now = self._agency:getTime()
	self._map:setArea(self._campaign:getArea()) -- A move can finish while this is open
	self._map:draw(self._agency:getCalls(), now, self._selectedId, self._hoveredId)
	if self._selectedId then
		local call = self._agency:getCall(self._selectedId)
		if call then
			CallDetails.draw(self._map:getBounds(), call, now, config.startHour)
			local nobody = #self._campaign:getFitPeople() == 0
			self._answerButton:setLabel(nobody and "All heroes injured" or "Answer")
			self._answerButton:draw(not nobody and self._answerButton:contains(self._mouseX, self._mouseY), nobody)
		end
	end

	self._standings:draw()
	self._management:draw(self._mouseX, self._mouseY)
	self._clockBar:draw(self._agency, self._mouseX, self._mouseY)
end

--- Pause, or back to the speed before it
---@param self AgencyScene
function AgencyScene:_togglePause()
	if self._agency:getSpeed() == 0 then
		self._agency:setSpeed(self._lastSpeed)
	else
		self._lastSpeed = self._agency:getSpeed()
		self._agency:setSpeed(0)
	end
end

--- Whether a point is in the selected call's details
---@param self AgencyScene
---@param x number
---@param y number
---@return boolean
function AgencyScene:_isInDetails(x, y)
	local call = self._selectedId and self._agency:getCall(self._selectedId)
	return call ~= nil and CallDetails.bounds(self._map:getBounds(), call):contains(x, y)
end

---@param self AgencyScene
---@param command Command
function AgencyScene:command(command)
	if command.name == "pause" then
		self:_togglePause()
		return
	end
	if command.name ~= "confirm" then
		return
	end

	local x, y = self._ui:fromScreen(command.x, command.y)
	local speed = self._clockBar:speedAt(x, y)
	local screen = self._management:screenAt(x, y)
	if screen then
		self._audio:play("click")
		self._onManage(screen)
	elseif speed then
		self._audio:play("click")
		if speed ~= 0 then
			self._lastSpeed = speed
		end
		self._agency:setSpeed(speed)
	elseif self:_isInDetails(x, y) then
		if self._answerButton:contains(x, y) and #self._campaign:getFitPeople() > 0 then
			self._audio:play("click")
			self._onAnswer(self._selectedId)
		end
	else
		local call = self._map:callAt(self._agency:getCalls(), x, y)
		self._selectedId = call and call.id
	end
end

---@param self AgencyScene
---@param x number
---@param y number
---@param _dx number
---@param _dy number
function AgencyScene:mousemoved(x, y, _dx, _dy)
	self._mouseX, self._mouseY = self._ui:fromScreen(x, y)
	local call = self._map:callAt(self._agency:getCalls(), self._mouseX, self._mouseY)
	self._hoveredId = call and call.id
end

return AgencyScene
