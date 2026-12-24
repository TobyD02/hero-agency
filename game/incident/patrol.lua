local class = require("core.class")
local config = require("game.config.incident")
local Pathfinding = require("core.math.pathfinding")
local PatrolTeam = require("game.incident.patrol_team")
local Vec2 = require("core.math.vec2")

--- How units with a home room move about it in teams
---@class Patrol
---@field _layout Layout
---@field _occupancy Occupancy
---@field _random fun(m: integer?): number Like math.random, for where and when units stroll
local Patrol = class()

---@param layout Layout
---@param occupancy Occupancy
---@param random fun(m: integer?): number
---@return Patrol
function Patrol.new(layout, occupancy, random)
	local self = { _layout = layout, _occupancy = occupancy, _random = random }
	return setmetatable(self, Patrol) --[[@as Patrol]]
end

--- Makes units who are in one room a team that patrols it
---@param self Patrol
---@param units Unit[]
---@param stays boolean? Whether they stay where the first of them is, only going back to it
function Patrol:settle(units, stays)
	local x, y = units[1]:getPosition():xy()
	local post = stays and Vec2.new(x, y) or nil
	local team = PatrolTeam.new(assert(self._layout:getRoom(x, y)), units, post)
	for _, unit in ipairs(units) do
		unit:setPatrol(team)
	end
end

---@param self Patrol
---@return number seconds How long a patrolling villain rests this time
function Patrol:_restTime()
	local spread = config.patrolLongestRest - config.patrolShortestRest
	return config.patrolShortestRest + self._random() * spread
end

--- Picks a floor tile of the team's room for its next leg, with a tile near it for each member, to
--- set off to after a rest
---@param self Patrol
---@param team PatrolTeam
function Patrol:_setOff(team)
	local spot = team:getPost()
	if not spot then
		local floor = self._layout:getFloor(team:getHome())
		spot = floor[self._random(#floor)] --[[@as Vec2]]
	end
	local tiles = self._layout:getNearest(spot, #team:getStanding())
	team:setLeg(spot, tiles, self:_restTime())
end

--- Walks a unit in a team a step towards its tile of the leg. Once every member has arrived or been
--- shut out, the team rests and goes somewhere else. One that is elsewhere heads back.
---@param self Patrol
---@param unit Unit
---@param dt number
function Patrol:walk(unit, dt)
	local team = unit:getPatrol()
	if not team or team:waitOut(unit, dt) then
		return
	end

	local goal = team:getTile(unit)
	if not goal then
		if team:isLegOver() then
			self:_setOff(team)
		end
		return
	end

	---@param x number
	---@param y number
	---@return boolean
	local function isOpen(x, y)
		return self._layout:isWalkable(x, y) and self._occupancy:isFree(Vec2.new(x, y), unit)
	end

	local path = goal ~= unit:getNextTile() and Pathfinding.find(unit:getNextTile(), goal, isOpen)
	local step = path and path[1]

	-- The search may end on a goal that someone else holds
	if step and self._occupancy:isFree(step, unit) then
		unit:stroll(step)
	else
		team:finish(unit)
	end
end

return Patrol
