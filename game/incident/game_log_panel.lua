local look = require("game.config.look")

--- Draws the game log like a chat window, in UI coordinates
local GameLogPanel = {}

local WIDTH = 330
local PADDING = 6
local BACKGROUND_COLOUR = { 0, 0, 0, 0.6 }

--- Grows upwards from its bottom left corner, and is not drawn while there is nothing to say
---@param lines string[] Newest last
---@param left number
---@param bottom number
function GameLogPanel.draw(lines, left, bottom)
	if #lines == 0 then
		return
	end

	local lineHeight = love.graphics.getFont():getHeight()
	local height = #lines * lineHeight + PADDING * 2
	local top = bottom - height

	love.graphics.setColor(BACKGROUND_COLOUR)
	love.graphics.rectangle("fill", left, top, WIDTH, height)
	love.graphics.setColor(look.textColour)
	for index, line in ipairs(lines) do
		love.graphics.print(line, left + PADDING, top + PADDING + (index - 1) * lineHeight)
	end
end

return GameLogPanel
