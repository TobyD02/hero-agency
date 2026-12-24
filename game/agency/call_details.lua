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
--- What the box says of a call beyond the agency, which it is that much taller for
local BEYOND_LINES = { "Beyond the agency", "No blame if ignored" }

--- Where the box goes: the bottom left of a panel
---@param panel Rect The map's panel
---@param call Call
---@return Rect
function CallDetails.bounds(panel, call)
	local px, py, _, ph = panel:getValues()
	local height = HEIGHT + (call.beyond and #BEYOND_LINES * LINE_HEIGHT or 0)
	return Rect.new(px + MARGIN, py + ph - height - MARGIN, WIDTH, height)
end

--- Where the button that answers the call goes, at the bottom of the box
---@param panel Rect
---@return Rect
function CallDetails.answerBounds(panel)
	local px, py, _, ph = panel:getValues()
	local top = py + ph - BUTTON_HEIGHT - MARGIN * 2
	return Rect.new(px + MARGIN * 2, top, WIDTH - MARGIN * 2, BUTTON_HEIGHT)
end

--- Draws the details of a call, without its button
---@param panel Rect The map's panel
---@param call Call
---@param now number Minutes
---@param startHour number
function CallDetails.draw(panel, call, now, startHour)
	local definition = calls[call.kind]
	local x, y = PanelFrame.draw(CallDetails.bounds(panel, call), "Call")

	love.graphics.setColor(look.textColour)
	local lines = {
		definition.stopType and definition.name .. " (" .. definition.stopType .. ")" or definition.name,
		"Difficulty " .. call.difficulty,
		"Time left " .. GameTime.length(call.expiresAt - now),
		"Came in " .. GameTime.clock(call.arrivedAt, startHour),
	}
	if call.beyond then
		for _, line in ipairs(BEYOND_LINES) do
			table.insert(lines, line)
		end
	end
	for index, line in ipairs(lines) do
		love.graphics.print(line, x, y + (index - 1) * LINE_HEIGHT)
	end
end

return CallDetails
