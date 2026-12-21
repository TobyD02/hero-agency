local PanelFrame = require("game.agency.panel_frame")
local look = require("game.config.look")
local GameTime = require("game.agency.game_time")
local Rect = require("core.math.rect")

--- The box on the map that says what a call is
---@class CallDetails
local CallDetails = {}

local LINE_HEIGHT = 20
local WIDTH = 190
local HEIGHT = 92
local MARGIN = 8

--- Draws the details of a call in the bottom left of a panel
---@param panel Rect The map's panel
---@param call Call
---@param now number Minutes
---@param startHour number
function CallDetails.draw(panel, call, now, startHour)
	local px, py, _, ph = panel:getValues()
	local bounds = Rect.new(px + MARGIN, py + ph - HEIGHT - MARGIN, WIDTH, HEIGHT)
	local x, y = PanelFrame.draw(bounds, "Call")

	love.graphics.setColor(look.textColour)
	local lines = {
		"Difficulty " .. call.difficulty,
		"Time left " .. GameTime.length(call.expiresAt - now),
		"Came in " .. GameTime.clock(call.arrivedAt, startHour),
	}
	for index, line in ipairs(lines) do
		love.graphics.print(line, x, y + (index - 1) * LINE_HEIGHT)
	end
end

return CallDetails
