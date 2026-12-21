local class = require("core.class")
---@alias MissionStopType
---| "start"
---| "combat"
---| "rescue"
---| "supply"
---| "boss"

---@alias IncidentOutcome
---| "won"
---| "lost"

---@class MissionStop
---@field id integer
---@field type MissionStopType
---@field connections number[] Ids of the stops on the next floor that this one leads to
---@field outcome IncidentOutcome? Unset until its incident has been played
local MissionStop = class()

---@param id integer
---@param type MissionStopType
---@param connections number[]
---@return MissionStop
function MissionStop.new(id, type, connections)
	local self = setmetatable({
		id = id,
		type = type,
		connections = connections,
	}, MissionStop)
	return self --[[@as MissionStop]]
end

return MissionStop
