local class = require("core.class")
local look = require("game.config.look")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local PanelFrame = require("game.agency.panel_frame")
local GameTime = require("game.agency.game_time")
local Headquarters = require("game.campaign.headquarters")

---@alias ManagementScreen "team"|"headquarters"

--- Running the agency: the team in short and the job under way, with the buttons that open the team
--- and headquarters screens, and what is to come
---@class ManagementPanel
---@field _bounds Rect
---@field _roster Roster
---@field _headquarters Headquarters
---@field _buttons table<ManagementScreen, Button>
local ManagementPanel = class()

local LINE_HEIGHT = 20
local BUTTON_HEIGHT = 32
local MARGIN = 8
--- Where the buttons go, below the title and the two lines, then what is under them
local BUTTON_TOP = 76
local JOB_TOP = 160
local LATER_TOP = 214
local LATER_COLOUR = { 0.6, 0.6, 0.65 }

---@param bounds Rect
---@param roster Roster
---@param headquarters Headquarters
---@return ManagementPanel
function ManagementPanel.new(bounds, roster, headquarters)
	local fields = { _roster = roster, _headquarters = headquarters }
	local self = setmetatable(fields, ManagementPanel) --[[@as ManagementPanel]]
	self:setBounds(bounds)
	return self
end

---@param self ManagementPanel
---@param bounds Rect
function ManagementPanel:setBounds(bounds)
	self._bounds = bounds
	local x, y, width = bounds:getValues()

	---@param place integer From 0, from the top
	---@param label string
	---@return Button
	local function button(place, label)
		local top = y + BUTTON_TOP + place * (BUTTON_HEIGHT + MARGIN)
		return Button.new(Rect.new(x + MARGIN, top, width - MARGIN * 2, BUTTON_HEIGHT), label, look.buttonColours)
	end
	self._buttons = { team = button(0, "Team and hiring"), headquarters = button(1, "Headquarters") }
end

--- The screen whose button is at a point, if one is
---@param self ManagementPanel
---@param x number
---@param y number
---@return ManagementScreen?
function ManagementPanel:screenAt(x, y)
	for screen, button in pairs(self._buttons) do
		if button:contains(x, y) then
			return screen
		end
	end
end

---@param self ManagementPanel
---@param mouseX number In the UI's coordinates
---@param mouseY number
function ManagementPanel:draw(mouseX, mouseY)
	local x, y = PanelFrame.draw(self._bounds, "Management")
	love.graphics.setColor(look.textColour)
	love.graphics.print("On the team: " .. #self._roster:getTeam(), x, y)
	love.graphics.print("Wages: " .. self._roster:getWageBill() .. " a day", x, y + LINE_HEIGHT)
	for _, button in pairs(self._buttons) do
		button:draw(button:contains(mouseX, mouseY))
	end

	local left, top = self._bounds:getValues()
	local job = self._headquarters:getJob()
	if job then
		love.graphics.setColor(look.highlightColour)
		love.graphics.print("Under way: " .. Headquarters.jobName(job), left + MARGIN, top + JOB_TOP)
		local remaining = GameTime.length(self._headquarters:getTimeLeft() --[[@as number]])
		love.graphics.print(remaining .. " left", left + MARGIN, top + JOB_TOP + LINE_HEIGHT)
	end

	love.graphics.setColor(LATER_COLOUR)
	love.graphics.print("Not built yet: training, scouting", left + MARGIN, top + LATER_TOP)
end

return ManagementPanel
