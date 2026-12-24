local look = require("game.config.look")

--- A box of text beside a hero's panel, so that it does not hide the one hovered
local PanelTooltip = {}

local PADDING = 6
local WIDTH = 190
--- For a hero's whole sheet
local SHEET_WIDTH = 300
local COLOUR = { 0.05, 0.05, 0.07 }
local GAP = 8

--- Draws to the left of the panel, moved up if it would run off the bottom of the window
---@param text string
---@param sheet boolean? Whether it is a whole sheet
---@param panel Rect
---@param windowHeight number
function PanelTooltip.draw(text, sheet, panel, windowHeight)
	local width = sheet and SHEET_WIDTH or WIDTH
	local font = love.graphics.getFont()
	local _, lines = font:getWrap(text, width)
	local height = #lines * font:getHeight() + PADDING * 2
	local boxWidth = width + PADDING * 2
	local panelLeft, panelTop = panel:getValues()
	local left = panelLeft - boxWidth - GAP
	local top = math.max(0, math.min(panelTop, windowHeight - height))
	love.graphics.setColor(COLOUR)
	love.graphics.rectangle("fill", left, top, boxWidth, height)
	love.graphics.setColor(look.buttonColours.line)
	love.graphics.rectangle("line", left, top, boxWidth, height)
	love.graphics.setColor(look.textColour)
	love.graphics.printf(text, left + PADDING, top + PADDING, width, "left")
end

return PanelTooltip
