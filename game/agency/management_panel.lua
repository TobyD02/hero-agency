local class = require("core.class")
local look = require("game.config.look")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local PanelFrame = require("game.agency.panel_frame")
local GameTime = require("game.agency.game_time")
local Headquarters = require("game.campaign.headquarters")

---@alias ManagementScreen "team"|"headquarters"

--- Running the agency: the team in short and the jobs under way, with the buttons that open the team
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
local JOBS_TOP = 160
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

	local later = self:_drawJobs()
	love.graphics.setColor(LATER_COLOUR)
	local left = self._bounds:getValues()
	love.graphics.print("Not built yet: training, scouting", left + MARGIN, later)
end

--- A line for each job under way, soonest first, with the time it has left
---@param self ManagementPanel
---@return number bottom Where what comes after them goes
function ManagementPanel:_drawJobs()
	local left, top, width = self._bounds:getValues()
	local y = top + JOBS_TOP
	local jobs = self._headquarters:getJobs()
	if #jobs == 0 then
		return y
	end

	love.graphics.setColor(look.highlightColour)
	love.graphics.print("Under way:", left + MARGIN, y)
	for _, job in ipairs(jobs) do
		y = y + LINE_HEIGHT
		love.graphics.print(Headquarters.jobName(job), left + MARGIN, y)
		local remaining = GameTime.length(self._headquarters:getTimeLeft(job))
		love.graphics.printf(remaining .. " left", left, y, width - MARGIN, "right")
	end

	return y + LINE_HEIGHT * 2
end

return ManagementPanel
