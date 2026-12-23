local class = require("core.class")
local Node = require("core.nodes.node")
local Rect = require("core.math.rect")
local Vec2 = require("core.math.vec2")

--- Shows the world in a window of any size. Its position is the point of the world at the middle of
--- the window. It zooms so that an area of the given size just fits, and what is left of a window of
--- another shape shows more of the world.
---
--- With a scale step, the zoom is kept to whole steps, the nearest to what fits, so that pixel art
--- is not stretched unevenly. It can then be zoomed out a step at a time.
---@class Camera : Node
---@field _areaWidth number
---@field _areaHeight number
---@field _width number The window's size
---@field _height number
---@field _limits Rect? What its position is kept inside
---@field _step number? What the scale is a multiple of. Without one it fits exactly.
---@field _stepsOut integer How many steps it is zoomed out by
local Camera = class(Node)

--- Starts centred on the area from (0, 0), for a window its size
---@param areaWidth number
---@param areaHeight number
---@param step number?
---@return Camera
function Camera.new(areaWidth, areaHeight, step)
	local self = setmetatable(Node.new(Vec2.new(areaWidth / 2, areaHeight / 2)), Camera) --[[@as Camera]]
	self._areaWidth, self._areaHeight = areaWidth, areaHeight
	self._width, self._height = areaWidth, areaHeight
	self._step, self._stepsOut = step, 0
	return self
end

---@param self Camera
---@param width number
---@param height number
function Camera:resize(width, height)
	self._width, self._height = width, height
end

--- Keeps the position inside a part of the world, so that it is never lost from view
---@param self Camera
---@param limits Rect In the world
function Camera:setLimits(limits)
	self._limits = limits
	self:centreOn(self:getPosition():xy())
end

--- Puts a point of the world at the middle of the window, or as near as the limits allow
---@param self Camera
---@param x number
---@param y number
function Camera:centreOn(x, y)
	if self._limits then
		local left, top, width, height = self._limits:getValues()
		x = math.max(left, math.min(x, left + width))
		y = math.max(top, math.min(y, top + height))
	end
	self:setPosition(Vec2.new(x, y))
end

--- Moves what is shown by a distance in the world
---@param self Camera
---@param dx number
---@param dy number
function Camera:pan(dx, dy)
	local x, y = self:getPosition():xy()
	self:centreOn(x + dx, y + dy)
end

--- How many steps make up the scale that suits the window, never none
---@param self Camera
---@param step number
---@return integer
function Camera:_fittedSteps(step)
	local fit = math.min(self._width / self._areaWidth, self._height / self._areaHeight)
	return math.max(1, math.floor(fit / step + 0.5))
end

--- Window pixels to a unit of the world
---@param self Camera
---@return number
function Camera:getScale()
	local step = self._step
	if not step then
		return math.min(self._width / self._areaWidth, self._height / self._areaHeight)
	end

	return step * math.max(1, self:_fittedSteps(step) - self._stepsOut)
end

--- Zooms in by some steps, or out by a negative number of them, about the middle of the window.
--- It goes no closer than the scale that suits the window, and no further out than one step's
--- scale. A camera without a step does not zoom.
---@param self Camera
---@param steps integer
function Camera:zoom(steps)
	if not self._step then
		return
	end

	local furthest = self:_fittedSteps(self._step) - 1
	-- A smaller window since the last zoom may have left it further out than it can now go
	local from = math.min(self._stepsOut, furthest)
	self._stepsOut = math.max(0, math.min(from - steps, furthest))
end

--- The part of the world the window shows
---@param self Camera
---@return Rect
function Camera:getView()
	local left, top = self:toWorld(0, 0)
	local scale = self:getScale()
	return Rect.new(left, top, self._width / scale, self._height / scale)
end

--- Where the world's (0, 0) is in the window
---@param self Camera
---@return number
---@return number
function Camera:_origin()
	local x, y = self:getPosition():xy()
	local scale = self:getScale()
	-- Whole pixels, so that nothing is blurred by starting between two
	return math.floor(self._width / 2 - x * scale), math.floor(self._height / 2 - y * scale)
end

---@param self Camera
---@param x number In the window, as are the results' opposites in `toScreen`
---@param y number
---@return number x
---@return number y
function Camera:toWorld(x, y)
	local left, top = self:_origin()
	local scale = self:getScale()
	return (x - left) / scale, (y - top) / scale
end

---@param self Camera
---@param x number In the world
---@param y number
---@return number x
---@return number y
function Camera:toScreen(x, y)
	local left, top = self:_origin()
	local scale = self:getScale()
	return left + x * scale, top + y * scale
end

---@param self Camera
---@param drawWorld fun() Draws in world coordinates
function Camera:draw(drawWorld)
	love.graphics.push("all")
	love.graphics.translate(self:_origin())
	love.graphics.scale(self:getScale())
	drawWorld()
	love.graphics.pop()
end

return Camera
