local config = require("game.config.mission")
local calls = require("game.content.calls")
local MissionMap = require("game.mission_map.mission_map")

--- What a call's mission is made of
---@class MissionPlan
---@field map MissionMap A single incident is a map with one stop after the start
---@field size MissionSize

local MissionPlan = {}

---@param call Call
---@param random RandomInteger Seeded with the call's seed
---@param agencySize integer The agency's, from 1
---@return MissionPlan
function MissionPlan.new(call, random, agencySize)
	local own = config.smallAgencies[agencySize]
	local size = own and own[call.difficulty] or config.difficulties[call.difficulty]
	local stops = random(size.minStops, size.maxStops)
	local lastType = size.boss and "boss" or calls[call.kind].stopType

	return { map = MissionMap.new(stops + 1, random, lastType), size = size }
end

return MissionPlan
