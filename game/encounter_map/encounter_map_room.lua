---@alias EncounterMapRoomType
---| "battle"
---| "rescue"
---| "shop"

---@class EncounterMapRoom
---@field _id number
---@field _type EncounterMapRoomType
---@field _connections number[]
---@field _cleared boolean
local EncounterMapRoom = {}
EncounterMapRoom.__index = EncounterMapRoom

---@generic TEncounterMapRoom : EncounterMapRoom
---@param self TEncounterMapRoom
---@param id number
---@param type EncounterMapRoomType
---@param connections table<number>
---@return TEncounterMapRoom
function EncounterMapRoom:new(id, type, connections)
	local obj = {
		_id = id,
		_type = type,
		_connections = connections,
		cleared = false,
	}
	setmetatable(obj, self)
	return obj
end

return EncounterMapRoom
