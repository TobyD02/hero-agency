local class = require("core.class")
---@alias MissionStopType
---| "start"
---| "combat"
---| "rescue"
---| "supply"
---| "boss"

---@class MissionStop
---@field id number
---@field type MissionStopType
---@field connections number[] Ids of the stops on the next floor that this one leads to
---@field cleared boolean
local MissionStop = class()

---@param id number
---@param type MissionStopType
---@param connections number[]
---@return MissionStop
function MissionStop.new(id, type, connections)
	local self = setmetatable({
		id = id,
		type = type,
		connections = connections,
		cleared = false,
	}, MissionStop)
	return self --[[@as MissionStop]]
end

return MissionStop
