local class = require("core.class")

--- Scales a picture of one size to fit a window of any size, keeping its shape, with bars down the
--- spare sides
---@class Viewport
---@field _width number The picture's size
---@field _height number
---@field _scale number
---@field _left number Where the picture's corner is in the window
---@field _top number
local Viewport = class()

--- Starts for a window the size of the picture
---@param width number
---@param height number
---@return Viewport
function Viewport.new(width, height)
	local self = setmetatable({ _width = width, _height = height, _scale = 1, _left = 0, _top = 0 }, Viewport)
	return self --[[@as Viewport]]
end

---@param self Viewport
---@param windowWidth number
---@param windowHeight number
function Viewport:resize(windowWidth, windowHeight)
	self._scale = math.min(windowWidth / self._width, windowHeight / self._height)
	-- Whole pixels, so that nothing is blurred by starting between two
	self._left = math.floor((windowWidth - self._width * self._scale) / 2)
	self._top = math.floor((windowHeight - self._height * self._scale) / 2)
end

--- A point in the window as a point in the picture, which is outside the picture if it is on a bar
---@param self Viewport
---@param x number
---@param y number
---@return number x
---@return number y
function Viewport:toPicture(x, y)
	return (x - self._left) / self._scale, (y - self._top) / self._scale
end

--- Draws the picture in its place, cut off at its edges
---@param self Viewport
---@param drawPicture fun() Draws in the picture's coordinates
function Viewport:draw(drawPicture)
	love.graphics.push("all")
	love.graphics.setScissor(self._left, self._top, self._width * self._scale, self._height * self._scale)
	love.graphics.translate(self._left, self._top)
	love.graphics.scale(self._scale)
	drawPicture()
	love.graphics.pop()
end

return Viewport
