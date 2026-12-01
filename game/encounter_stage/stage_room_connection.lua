local Vec2 = require("core.math.vec2")

---@class StageRoomConnection
---@field _connectionDirection Vec2
---@field _connectionPosition Vec2
---@field _connected boolean
local StageRoomConnection = {}
StageRoomConnection.__index = StageRoomConnection

---@generic TStageRoomConnection : StageRoomConnection
---@param self TStageRoomConnection
---@param connectionDirection Vec2
---@param connectionPosition Vec2
---@return TStageRoomConnection
function StageRoomConnection:new(connectionDirection, connectionPosition)
	local obj = {
		_connectionPosition = connectionPosition,
		_connectionDirection = connectionDirection,
		_connected = false,
	}

	setmetatable(obj, self)
	return obj
end

---@param self StageRoomConnection
---@param connected boolean
function StageRoomConnection:setConnected(connected)
	self._connected = connected
end

return StageRoomConnection
