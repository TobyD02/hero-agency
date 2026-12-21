local class = require("core.class")

---@alias Colour number[] Red, green and blue, each from 0 to 1

---@class ButtonColours
---@field fill Colour
---@field hover Colour
---@field line Colour The outline
---@field text Colour The label
---@field disabled Colour? The outline and label of a button that can't be used

--- A clickable labelled box in its UI layer's coordinates
---@class Button
---@field _bounds Rect
---@field _label string
---@field _colours ButtonColours
local Button = class()

---@param bounds Rect
---@param label string
---@param colours ButtonColours
---@return Button
function Button.new(bounds, label, colours)
	local self = setmetatable({ _bounds = bounds, _label = label, _colours = colours }, Button)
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
---@param label string
function Button:setLabel(label)
	self._label = label
end

---@param self Button
---@param hovered boolean
---@param disabled boolean? Drawn in the disabled colour, if the button was given one
function Button:draw(hovered, disabled)
	local disabledColour = disabled and self._colours.disabled
	local x, y, width, height = self._bounds:getValues()
	local textHeight = love.graphics.getFont():getHeight()

	if hovered then
		love.graphics.setColor(self._colours.hover)
	else
		love.graphics.setColor(self._colours.fill)
	end
	love.graphics.rectangle("fill", x, y, width, height)

	love.graphics.setColor(disabledColour or self._colours.line)
	love.graphics.rectangle("line", x, y, width, height)
	love.graphics.setColor(disabledColour or self._colours.text)
	love.graphics.printf(self._label, x, y + (height - textHeight) / 2, width, "center")
end

return Button
