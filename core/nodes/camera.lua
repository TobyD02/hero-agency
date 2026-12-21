local class = require("core.class")
local Node = require("core.nodes.node")
local Vec2 = require("core.math.vec2")

--- Shows the world in a window of any size. Its position is the point of the world at the middle of
--- the window. It zooms so that an area of the given size just fits, and what is left of a window of
--- another shape shows more of the world.
---@class Camera : Node
---@field _areaWidth number
---@field _areaHeight number
---@field _width number The window's size
---@field _height number
---@field _limits Rect? What its position is kept inside
local Camera = class(Node)

--- Starts centred on the area from (0, 0), for a window its size
---@param areaWidth number
---@param areaHeight number
---@return Camera
function Camera.new(areaWidth, areaHeight)
	local self = setmetatable(Node.new(Vec2.new(areaWidth / 2, areaHeight / 2)), Camera) --[[@as Camera]]
	self._areaWidth, self._areaHeight = areaWidth, areaHeight
	self._width, self._height = areaWidth, areaHeight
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

--- Window pixels to a unit of the world
---@param self Camera
---@return number
function Camera:getScale()
	return math.min(self._width / self._areaWidth, self._height / self._areaHeight)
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
