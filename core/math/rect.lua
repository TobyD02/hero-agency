local class = require("core.class")
---@class Rect
---@field _x number
---@field _y number
---@field _width number
---@field _height number
local Rect = class()

---@param x number
---@param y number
---@param width number
---@param height number
---@return Rect
function Rect.new(x, y, width, height)
	local self = setmetatable({ _x = x, _y = y, _width = width, _height = height }, Rect)
	return self --[[@as Rect]]
end

---@param self Rect
---@return number
---@return number
---@return number
---@return number
function Rect:getValues()
	return self._x, self._y, self._width, self._height
end

--- Whether the point is inside, edges included
---@param self Rect
---@param x number
---@param y number
---@return boolean
function Rect:contains(x, y)
	return x >= self._x and x <= self._x + self._width and y >= self._y and y <= self._y + self._height
end

return Rect
