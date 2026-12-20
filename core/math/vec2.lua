local class = require("core.class")
---@class Vec2
---@field _x number
---@field _y number
---@operator add(Vec2): Vec2
---@operator sub(Vec2): Vec2
---@operator mul(Vec2|number): Vec2
local Vec2 = class()

---@param x number
---@param y number
---@return Vec2
function Vec2.new(x, y)
	local self = setmetatable({ _x = x, _y = y }, Vec2)
	return self --[[@as Vec2]]
end

---@param self Vec2
---@return number
---@return number
function Vec2:xy()
	return self._x, self._y
end

---@param self Vec2
---@param x number
---@param y number
function Vec2:move(x, y)
	self._x = self._x + x
	self._y = self._y + y
end

---@param self Vec2
---@return Vec2
function Vec2:opposite()
	return Vec2.new(self._x * -1, self._y * -1)
end

--- Overloads
---@param a Vec2
---@param b Vec2|number
---@return Vec2
function Vec2.__mul(a, b)
	if type(b) == "number" then
		return Vec2.new(a._x * b, a._y * b)
	end

	return Vec2.new(a._x * b._x, a._y * b._y)
end

---@param a Vec2
---@param b Vec2
---@return Vec2
function Vec2.__add(a, b)
	return Vec2.new(a._x + b._x, a._y + b._y)
end

---@param a Vec2
---@param b Vec2
---@return Vec2
function Vec2.__sub(a, b)
	return Vec2.new(a._x - b._x, a._y - b._y)
end

---@param a Vec2
---@param b Vec2
---@return boolean
function Vec2.__eq(a, b)
	return a._x == b._x and a._y == b._y
end

--- Constants
Vec2.ZERO = Vec2.new(0, 0)
Vec2.ONE = Vec2.new(1, 1)
Vec2.UP = Vec2.new(0, -1)
Vec2.DOWN = Vec2.new(0, 1)
Vec2.LEFT = Vec2.new(-1, 0)
Vec2.RIGHT = Vec2.new(1, 0)

return Vec2
