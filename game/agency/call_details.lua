local PanelFrame = require("game.agency.panel_frame")
local look = require("game.config.look")
local GameTime = require("game.agency.game_time")
local calls = require("game.content.calls")
local Rect = require("core.math.rect")

--- The box on the map that says what a call is
---@class CallDetails
local CallDetails = {}

local LINE_HEIGHT = 20
local WIDTH = 190
local HEIGHT = 148
local MARGIN = 8
local BUTTON_HEIGHT = 28

--- Where the box goes: the bottom left of a panel
---@param panel Rect The map's panel
---@return Rect
function CallDetails.bounds(panel)
	local px, py, _, ph = panel:getValues()
	return Rect.new(px + MARGIN, py + ph - HEIGHT - MARGIN, WIDTH, HEIGHT)
end

--- Where the button that answers the call goes, at the bottom of the box
---@param panel Rect
---@return Rect
function CallDetails.answerBounds(panel)
	local x, y, width, height = CallDetails.bounds(panel):getValues()
	return Rect.new(x + MARGIN, y + height - BUTTON_HEIGHT - MARGIN, width - MARGIN * 2, BUTTON_HEIGHT)
end

--- Draws the details of a call, without its button
---@param panel Rect The map's panel
---@param call Call
---@param now number Minutes
---@param startHour number
function CallDetails.draw(panel, call, now, startHour)
	local definition = calls[call.kind]
	local x, y = PanelFrame.draw(CallDetails.bounds(panel), "Call")

	love.graphics.setColor(look.textColour)
	local lines = {
		definition.stopType and definition.name .. " (" .. definition.stopType .. ")" or definition.name,
		"Difficulty " .. call.difficulty,
		"Time left " .. GameTime.length(call.expiresAt - now),
		"Came in " .. GameTime.clock(call.arrivedAt, startHour),
	}
	for index, line in ipairs(lines) do
		love.graphics.print(line, x, y + (index - 1) * LINE_HEIGHT)
	end
end

return CallDetails
