local class = require("core.class")
local Log = require("core.log")
local config = require("game.config.mission")
local MissionStop = require("game.mission_map.mission_stop")

--- Returns a whole number from `min` to `max`, like `math.random`
---@alias RandomInteger fun(min: integer, max: integer): integer

--- A branching route of stops arranged in floors, from a single start to a single boss.
--- Holds no drawing state.
---@class MissionMap
---@field _stops table<number, MissionStop>
---@field _floors MissionStop[][] Start floor first, each floor ordered left to right
---@field _currentStop MissionStop
local MissionMap = class()

---@param random RandomInteger
---@return MissionStopType
local function randomStopType(random)
	---@type MissionStopType[]
	local stopTypes = { "combat", "rescue", "supply" }

	return stopTypes[random(1, #stopTypes)]
end

--- Connects two neighbouring floors so that every stop has a way up and a way in,
--- and no two connections cross or repeat.
---@param lower MissionStop[]
---@param upper MissionStop[]
---@param random RandomInteger
local function connectFloors(lower, upper, random)
	local i, j = 1, 1
	table.insert(lower[i].connections, upper[j].id)

	-- Walk both floors left to right, never stepping back, so connections cannot cross
	while i < #lower or j < #upper do
		local step = random(1, 3)
		local stepLower = i < #lower and (j == #upper or step ~= 2)
		local stepUpper = j < #upper and (i == #lower or step ~= 1)

		if stepLower then
			i = i + 1
		end
		if stepUpper then
			j = j + 1
		end

		table.insert(lower[i].connections, upper[j].id)
	end
end

--- Generates a map with the current stop at the start
---@param floorCount integer Including the start and boss floors, at least 2
---@param random RandomInteger
---@return MissionMap
function MissionMap.new(floorCount, random)
	local self = setmetatable({ _stops = {}, _floors = {} }, MissionMap) --[[@as MissionMap]]

	local nextStopId = 1

	-- One floor between start and boss is all rescues, so that every route has one
	local rescueFloor = floorCount > 2 and random(2, floorCount - 1)

	for floor = 1, floorCount do
		local stopCount = 1
		if floor > 1 and floor < floorCount then
			stopCount = random(config.minStopsPerFloor, config.maxStopsPerFloor)
		end

		self._floors[floor] = {}

		for index = 1, stopCount do
			local stopType
			if floor == 1 then
				stopType = "start"
			elseif floor == floorCount then
				stopType = "boss"
			elseif floor == rescueFloor then
				stopType = "rescue"
			else
				stopType = randomStopType(random)
			end

			local stop = MissionStop.new(nextStopId, stopType, {})
			self._stops[stop.id] = stop
			self._floors[floor][index] = stop

			nextStopId = nextStopId + 1
		end
	end

	for floor = 1, floorCount - 1 do
		connectFloors(self._floors[floor], self._floors[floor + 1], random)
	end

	self._currentStop = self._floors[1][1]
	Log.debug("Map generated", { floors = floorCount, stops = nextStopId - 1 })

	return self
end

---@param self MissionMap
---@return MissionStop[][]
function MissionMap:getFloors()
	return self._floors
end

---@param self MissionMap
---@param id number
---@return MissionStop
function MissionMap:getStop(id)
	return self._stops[id]
end

---@param self MissionMap
---@return MissionStop
function MissionMap:getCurrentStop()
	return self._currentStop
end

--- Whether the stop can be moved to from the current one
---@param self MissionMap
---@param id number
---@return boolean
function MissionMap:isReachable(id)
	for _, connectedId in ipairs(self._currentStop.connections) do
		if connectedId == id then
			return true
		end
	end

	return false
end

--- Moves to the stop if it is reachable
---@param self MissionMap
---@param id number
---@return boolean moved
function MissionMap:moveTo(id)
	if not self:isReachable(id) then
		return false
	end

	self._currentStop = self._stops[id]

	return true
end

--- Records how the incident at the current stop ended
---@param self MissionMap
---@param outcome IncidentOutcome
function MissionMap:finishCurrentStop(outcome)
	self._currentStop.outcome = outcome
end

return MissionMap
