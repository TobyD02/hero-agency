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
