local class = require("core.class")

--- A clickable labelled box in screen coordinates
---@class Button
---@field _bounds Rect
---@field _label string
local Button = class()

local FILL_COLOUR = { 0.12, 0.12, 0.12 }
local HOVER_COLOUR = { 0.45, 0.38, 0.15 }
local LINE_COLOUR = { 1, 1, 1 }

---@param bounds Rect
---@param label string
---@return Button
function Button.new(bounds, label)
	local self = setmetatable({ _bounds = bounds, _label = label }, Button)
	return self --[[@as Button]]
end

---@param self Button
---@param x number
---@param y number
---@return boolean
function Button:contains(x, y)
	return self._bounds:contains(x, y)
end

---@param self Button
---@param hovered boolean
function Button:draw(hovered)
	local x, y, width, height = self._bounds:getValues()
	local textHeight = love.graphics.getFont():getHeight()

	if hovered then
		love.graphics.setColor(HOVER_COLOUR)
	else
		love.graphics.setColor(FILL_COLOUR)
	end
	love.graphics.rectangle("fill", x, y, width, height)

	love.graphics.setColor(LINE_COLOUR)
	love.graphics.rectangle("line", x, y, width, height)
	love.graphics.printf(self._label, x, y + (height - textHeight) / 2, width, "center")
end

return Button
