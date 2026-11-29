local Vec2 = require("core.math.vec2")

---@enum ConnectionDirection
local ConnectionDirection = {
	left = 0,
	right = 1,
	up = 2,
	down = 3,
}

---@param self ConnectionDirection
function ConnectionDirection:opposite()
	if self == ConnectionDirection.left then
		return ConnectionDirection.right
	end

	if self == ConnectionDirection.right then
		return ConnectionDirection.left
	end

	if self == ConnectionDirection.down then
		return ConnectionDirection.up
	end

	if self == ConnectionDirection.up then
		return ConnectionDirection.down
	end
end

---@class StageRoomConnection
---@field _connectionDirection ConnectionDirection
---@field _connectionPosition Vec2
local StageRoomConnection = {}
StageRoomConnection.__index = StageRoomConnection

---@generic TStageRoomConnection : StageRoomConnection
---@param self TStageRoomConnection
---@param connectionDirection ConnectionDirection
---@param connectionPosition Vec2
---@return TStageRoomConnection
function StageRoomConnection:new(connectionDirection, connectionPosition)
	local obj = {
		_connectionPosition = connectionPosition,
		_connectionDirection = connectionDirection,
	}

	setmetatable(obj, self)
	return obj
end

return {
	StageRoomConnection = StageRoomConnection,
	ConnectionDirection = ConnectionDirection,
}
