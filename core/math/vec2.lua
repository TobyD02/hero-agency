---@class Vec2
---@field _x number
---@field _y number
local Vec2 = {}
Vec2.__index = Vec2

---@generic TVec2: Vec2
---@param x number
---@param y number
---@return TVec2
function Vec2:new(x, y)
	local obj = {
		_x = x,
		_y = y,
	}

	setmetatable(obj, self)
	return obj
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
	return Vec2:new(self._x * -1, self._y * -1)
end

--- Overloads
--- @param a Vec2
--- @param b Vec2|number
function Vec2.__mul(a, b)
	if type(b) == "number" then
		return Vec2:new(a._x * b, a._y * b)
	end

	return Vec2:new(a._x * b._x, a._y * b._y)
end

---@param a Vec2
---@param b Vec2
function Vec2.__add(a, b)
	return Vec2:new(a._x + b._x, a._y + b._y)
end

---@param a Vec2
---@param b Vec2
function Vec2.__sub(a, b)
	return Vec2:new(a._x - b._x, a._y - b._y)
end

---@param a Vec2
---@param b Vec2
Vec2.__eq = function(a, b)
	return a._x == b._x and a._y == b._y
end

--- Constants
Vec2.ZERO = Vec2:new(0, 0)
Vec2.ONE = Vec2:new(1, 1)
Vec2.UP = Vec2:new(0, -1)
Vec2.DOWN = Vec2:new(0, 1)
Vec2.LEFT = Vec2:new(-1, 0)
Vec2.RIGHT = Vec2:new(1, 0)

return Vec2
