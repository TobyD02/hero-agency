local class = require("core.class")
local config = require("game.config.incident")
local Pathfinding = require("core.math.pathfinding")
local Vec2 = require("core.math.vec2")

--- How a unit with a home room moves about it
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

--- Gives a unit the room it is in as home, where it rests before first setting off
---@param self Patrol
---@param unit Unit
function Patrol:settle(unit)
	local x, y = unit:getPosition():xy()
	unit:setHome(assert(self._layout:getRoom(x, y)), self:_restTime())
end

---@param self Patrol
---@return number seconds How long a patrolling villain rests this time
function Patrol:_restTime()
	local spread = config.patrolLongestRest - config.patrolShortestRest
	return config.patrolShortestRest + self._random() * spread
end

--- Walks a unit with a home a step towards a random tile of it, resting on arrival. A unit that is
--- elsewhere heads back. One that is shut out rests and then picks another tile.
---@param self Patrol
---@param unit Unit
---@param dt number
function Patrol:walk(unit, dt)
	local patrol = unit:getPatrol()
	if not patrol or patrol:waitOut(dt) then
		return
	end

	local goal = patrol:getTile()
	if not goal then
		local floor = self._layout:getFloor(patrol:getHome())
		goal = floor[self._random(#floor)] --[[@as Vec2]]
		patrol:setTile(goal)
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
		patrol:rest(self:_restTime())
	end
end

return Patrol
