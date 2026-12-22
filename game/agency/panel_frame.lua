local look = require("game.config.look")

--- The box and title that each panel of the agency screen is drawn in
---@class PanelFrame
local PanelFrame = {}

local BACKGROUND = { 0.08, 0.09, 0.11 }
local LINE = { 0.4, 0.4, 0.45 }
local TITLE_PADDING = 6
--- The room the title takes, so that what fills a panel can be kept below it
PanelFrame.TITLE_HEIGHT = TITLE_PADDING * 2 + look.fontSize

--- Draws the box and its title
---@param bounds Rect
---@param title string
---@return number x The top left of what is inside, below the title
---@return number y
function PanelFrame.draw(bounds, title)
	local x, y, width, height = bounds:getValues()
	love.graphics.setColor(BACKGROUND)
	love.graphics.rectangle("fill", x, y, width, height)
	love.graphics.setColor(LINE)
	love.graphics.rectangle("line", x, y, width, height)

	love.graphics.setColor(look.textColour)
	love.graphics.print(title, x + TITLE_PADDING, y + TITLE_PADDING)
	return x + TITLE_PADDING, y + TITLE_PADDING * 2 + love.graphics.getFont():getHeight()
end

return PanelFrame
