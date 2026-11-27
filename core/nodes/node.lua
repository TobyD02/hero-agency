local Vec2 = require("core.math.vec2")

---@class Node
---@field _position Vec2
local Node = {}
Node.__index = Node

---@generic TNode : Node
---@param self TNode
---@param position Vec2|nil
---@return TNode
function Node:new(position)
	if position == nil then
		position = Vec2:new(0, 0)
	end

	local obj = {
		_position = position,
	}

	setmetatable(obj, self)
	return obj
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

return Node
