---@alias EncounterMapStageType
---| "battle"
---| "rescue"
---| "shop"

---@class EncounterMapStage
---@field _id number
---@field _type EncounterMapStageType
---@field _connections number[]
---@field _cleared boolean
local EncounterMapStage = {}
EncounterMapStage.__index = EncounterMapStage

---@generic TEncounterMapStage : EncounterMapStage
---@param self TEncounterMapStage
---@param id number
---@param type EncounterMapStageType
---@param connections table<number>
---@return TEncounterMapStage
function EncounterMapStage:new(id, type, connections)
	local obj = {
		_id = id,
		_type = type,
		_connections = connections,
		cleared = false,
	}
	setmetatable(obj, self)
	return obj
end

return EncounterMapStage
