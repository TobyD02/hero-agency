local class = require("core.class")
---@alias EncounterMapStageType
---| "battle"
---| "rescue"
---| "shop"

---@class EncounterMapStage
---@field id number
---@field type EncounterMapStageType
---@field connections number[]
---@field cleared boolean
local EncounterMapStage = class()

---@param id number
---@param type EncounterMapStageType
---@param connections number[]
---@return EncounterMapStage
function EncounterMapStage.new(id, type, connections)
	local self = setmetatable({
		id = id,
		type = type,
		connections = connections,
		cleared = false,
	}, EncounterMapStage)
	return self --[[@as EncounterMapStage]]
end

return EncounterMapStage
