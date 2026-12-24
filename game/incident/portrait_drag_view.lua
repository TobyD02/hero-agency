local look = require("game.config.look")
local Vec2 = require("core.math.vec2")

--- Draws a portrait being dragged, in UI coordinates: the portrait at the pointer, what letting go
--- would do in words, and the group it would join picked out
local PortraitDragView = {}

local TEXT_GAP = 28
local TEXT_PADDING = 4
local TEXT_BACKGROUND = { 0.05, 0.05, 0.07 }
local TARGET_LINE_WIDTH = 3

--- What letting go would do
---@param column HeroColumn
---@param from integer The group the hero is in
---@param into integer? The one they would move to
---@return string
function PortraitDragView.describe(column, from, into)
	if not into then
		return "Stays in group " .. from
	end
	for _, block in ipairs(column:getBlocks()) do
		if block.number == into then
			return "Join group " .. into
		end
	end

	return "New group " .. into
end

---@param column HeroColumn
---@param from integer The group the hero is in
---@param into integer? The one they would move to
---@param portrait Sprite
---@param x number The pointer
---@param y number
---@param windowWidth number
function PortraitDragView.draw(column, from, into, portrait, x, y, windowWidth)
	for _, block in ipairs(column:getBlocks()) do
		if block.number == into then
			local left, top, width, height = block.bounds:getValues()
			local lineWidth = love.graphics.getLineWidth()
			love.graphics.setLineWidth(TARGET_LINE_WIDTH)
			love.graphics.setColor(look.highlightColour)
			love.graphics.rectangle("line", left, top, width, height)
			love.graphics.setLineWidth(lineWidth)
		end
	end

	portrait:setPosition(Vec2.new(x, y))
	portrait:draw()

	local text = PortraitDragView.describe(column, from, into)
	local font = love.graphics.getFont()
	local width = font:getWidth(text) + TEXT_PADDING * 2
	-- Centred under the portrait, but inside the window at its right edge, where the panels are
	local left = math.min(x - width / 2, windowWidth - width)
	love.graphics.setColor(TEXT_BACKGROUND)
	love.graphics.rectangle("fill", left, y + TEXT_GAP, width, font:getHeight() + TEXT_PADDING * 2)
	love.graphics.setColor(into and look.highlightColour or look.textColour)
	love.graphics.print(text, left + TEXT_PADDING, y + TEXT_GAP + TEXT_PADDING)
end

return PortraitDragView
