---@class Rect
---@field _x number
---@field _y number
---@field _width number
---@field _height number
local Rect = {}
Rect.__index = Rect

---@generic TRect : Rect
---@param self TRect
---@param x number
---@param y number
---@param width number
---@param height number
function Rect:new(x, y, width, height)
	local obj = {
		_x = x,
		_y = y,
		_width = width,
		_height = height,
	}

	setmetatable(obj, self)
	return obj
end

---@param self Rect
---@return number
---@return number
---@return number
---@return number
function Rect:getValues()
	return self._x, self._y, self._width, self._height
end

return Rect
