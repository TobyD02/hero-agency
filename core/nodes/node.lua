local class = require("core.class")
local Vec2 = require("core.math.vec2")

---@class Node
---@field _position Vec2
local Node = class()

---@param position Vec2?
---@return Node
function Node.new(position)
	local self = setmetatable({ _position = position or Vec2.new(0, 0) }, Node)
	return self --[[@as Node]]
end

---@param self Node
---@param x number
---@param y number
function Node:move(x, y)
	self._position:move(x, y)
end

---@param self Node
---@param position Vec2
function Node:setPosition(position)
	self._position = position
end

---@param self Node
---@return Vec2
function Node:getPosition()
	return self._position
end

return Node
