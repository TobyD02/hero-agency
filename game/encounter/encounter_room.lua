---@alias EncounterRoomType
---| "battle"
---| "rescue"
---| "shop"

---@class EncounterRoom
---@field _id number
---@field _type EncounterRoomType
---@field _connections number[]
---@field _cleared boolean
local EncounterRoom = {}
EncounterRoom.__index = EncounterRoom

---@generic TEncounterRoom : EncounterRoom
---@param self TEncounterRoom
---@param id number
---@param type EncounterRoomType
---@param connections table<number>
---@return TEncounterRoom
function EncounterRoom:new(id, type, connections)
	local obj = {
		_id = id,
		_type = type,
		_connections = connections,
		cleared = false,
	}
	setmetatable(obj, self)
	return obj
end

return EncounterRoom
