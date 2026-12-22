local class = require("core.class")
local look = require("game.config.look")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local PanelFrame = require("game.agency.panel_frame")

--- Running the agency: the team in short, with the button that opens its screen, and what is to come
---@class ManagementPanel
---@field _bounds Rect
---@field _roster Roster
---@field _button Button
local ManagementPanel = class()

local LINE_HEIGHT = 20
local BUTTON_HEIGHT = 32
local MARGIN = 8
--- Where the button goes, below the title and the two lines
local BUTTON_TOP = 76
local LATER_TOP = 130
local LATER_COLOUR = { 0.6, 0.6, 0.65 }

---@param bounds Rect
---@param roster Roster
---@return ManagementPanel
function ManagementPanel.new(bounds, roster)
	local self = setmetatable({ _roster = roster }, ManagementPanel) --[[@as ManagementPanel]]
	self:setBounds(bounds)
	return self
end

---@param self ManagementPanel
---@param bounds Rect
function ManagementPanel:setBounds(bounds)
	self._bounds = bounds
	local x, y, width = bounds:getValues()
	local button = Rect.new(x + MARGIN, y + BUTTON_TOP, width - MARGIN * 2, BUTTON_HEIGHT)
	self._button = Button.new(button, "Team and hiring", look.buttonColours)
end

---@param self ManagementPanel
---@param x number
---@param y number
---@return boolean
function ManagementPanel:buttonAt(x, y)
	return self._button:contains(x, y)
end

---@param self ManagementPanel
---@param mouseX number In the UI's coordinates
---@param mouseY number
function ManagementPanel:draw(mouseX, mouseY)
	local x, y = PanelFrame.draw(self._bounds, "Management")
	love.graphics.setColor(look.textColour)
	love.graphics.print("On the team: " .. #self._roster:getTeam(), x, y)
	love.graphics.print("Wages: " .. self._roster:getWageBill() .. " a day", x, y + LINE_HEIGHT)
	self._button:draw(self._button:contains(mouseX, mouseY))

	local left, top = self._bounds:getValues()
	love.graphics.setColor(LATER_COLOUR)
	love.graphics.print("Not built yet: training, facilities, scouting", left + MARGIN, top + LATER_TOP)
end

return ManagementPanel
