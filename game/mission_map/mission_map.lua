local class = require("core.class")
local Log = require("core.log")
local config = require("game.config.mission")
local MissionStop = require("game.mission_map.mission_stop")

--- Returns a whole number from `min` to `max`, like `math.random`
---@alias RandomInteger fun(min: integer, max: integer): integer

--- Where a stop or a link between two stops stands: on the route `taken`, one step away (`next`),
--- further `ahead` but still to be had, or `gone` for good
---@alias RouteState "taken"|"next"|"ahead"|"gone"

--- A branching route of stops arranged in floors, from a single start to a single last stop, which
--- may be a boss. Holds no drawing state.
---@class MissionMap
---@field _stops table<number, MissionStop>
---@field _floors MissionStop[][] Start floor first, each floor ordered left to right
---@field _currentStop MissionStop
---@field _route integer[] IDs of the stops moved through, from the start to the current one
local MissionMap = class()

---@param random RandomInteger
---@return MissionStopType
local function randomStopType(random)
	local roll = random(1, config.combatWeight + config.rescueWeight)

	return roll <= config.combatWeight and "combat" or "rescue"
end

--- The floors that get a supply stop. No two are next to each other, so no route has two in a row.
--- The first floor after the start is left out, as the squad is still unhurt there.
---@param floorCount integer
---@param rescueFloor integer|false
---@param random RandomInteger
---@return table<integer, boolean>
local function chooseSupplyFloors(floorCount, rescueFloor, random)
	local candidates = {}
	for floor = 3, floorCount - 1 do
		if floor ~= rescueFloor then
			table.insert(candidates, floor)
		end
	end

	local chosen = {}
	local wanted = math.max(1, math.floor(floorCount / config.floorsPerSupply))

	while wanted > 0 and #candidates > 0 do
		local floor = table.remove(candidates, random(1, #candidates)) --[[@as integer]]

		if not chosen[floor - 1] and not chosen[floor + 1] then
			chosen[floor] = true
			wanted = wanted - 1
		end
	end

	return chosen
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
---@param floorCount integer Including the start and last floors, at least 2
---@param random RandomInteger
---@param lastType MissionStopType? What the last stop is. Left out, combat or rescue.
---@return MissionMap
function MissionMap.new(floorCount, random, lastType)
	local self = setmetatable({ _stops = {}, _floors = {} }, MissionMap) --[[@as MissionMap]]

	local nextStopId = 1

	-- One floor between start and last is all rescues, so that every route has one
	local rescueFloor = floorCount > 2 and random(2, floorCount - 1)
	-- Only one stop on each of these, so a route can't have more supply stops than there are floors
	local supplyFloors = {}
	if floorCount - 1 >= config.minStopsForSupply then
		supplyFloors = chooseSupplyFloors(floorCount, rescueFloor, random)
	end

	for floor = 1, floorCount do
		local stopCount = 1
		if floor > 1 and floor < floorCount then
			stopCount = random(config.minStopsPerFloor, config.maxStopsPerFloor)
		end

		local supplyIndex = supplyFloors[floor] and random(1, stopCount)
		self._floors[floor] = {}

		for index = 1, stopCount do
			local stopType
			if floor == 1 then
				stopType = "start"
			elseif floor == floorCount then
				stopType = lastType or randomStopType(random)
			elseif floor == rescueFloor then
				stopType = "rescue"
			elseif index == supplyIndex then
				stopType = "supply"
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
	self._route = { self._currentStop.id }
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

--- Whether any route on from the current stop passes through this one
---@param self MissionMap
---@param id number
---@return boolean
function MissionMap:_isAhead(id)
	local queue, seen = { self._currentStop }, {}
	local next = 1
	while queue[next] do
		for _, connectedId in ipairs(queue[next].connections) do
			if connectedId == id then
				return true
			end
			if not seen[connectedId] then
				seen[connectedId] = true
				table.insert(queue, self._stops[connectedId])
			end
		end
		next = next + 1
	end

	return false
end

---@param self MissionMap
---@param id number
---@return RouteState
function MissionMap:getStopState(id)
	for _, visited in ipairs(self._route) do
		if visited == id then
			return "taken"
		end
	end

	if self:isReachable(id) then
		return "next"
	end
	return self:_isAhead(id) and "ahead" or "gone"
end

--- The state of the link from a stop to one it connects to
---@param self MissionMap
---@param fromId number
---@param toId number
---@return RouteState
function MissionMap:getLinkState(fromId, toId)
	for index = 2, #self._route do
		if self._route[index - 1] == fromId and self._route[index] == toId then
			return "taken"
		end
	end

	if fromId == self._currentStop.id then
		return "next"
	end
	return self:_isAhead(fromId) and "ahead" or "gone"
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
	table.insert(self._route, id)

	return true
end

--- Records how the incident at the current stop ended
---@param self MissionMap
---@param outcome IncidentOutcome
function MissionMap:finishCurrentStop(outcome)
	self._currentStop.outcome = outcome
end

return MissionMap
