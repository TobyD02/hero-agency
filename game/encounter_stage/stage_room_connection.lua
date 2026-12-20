local class = require("core.class")
---@class StageRoomConnection
---@field direction Vec2
---@field position Vec2
---@field connected boolean
local StageRoomConnection = class()

---@param direction Vec2
---@param position Vec2
---@return StageRoomConnection
function StageRoomConnection.new(direction, position)
	local self = setmetatable({ direction = direction, position = position, connected = false }, StageRoomConnection)
	return self --[[@as StageRoomConnection]]
end

---@param self StageRoomConnection
---@param connected boolean
function StageRoomConnection:setConnected(connected)
	self.connected = connected
end

return StageRoomConnection
