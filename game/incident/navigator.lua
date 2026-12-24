local class = require("core.class")
local Pathfinding = require("core.math.pathfinding")
local Vec2 = require("core.math.vec2")

--- How units get at each other: walking distances, steps and reach
---@class Navigator
---@field _layout Layout
---@field _occupancy Occupancy
---@field _visibility Visibility Heroes plan only over what has been discovered
local Navigator = class()

--- Far enough to hit any of the eight neighbouring tiles
local REACH = 1.5

---@param layout Layout
---@param occupancy Occupancy
---@param visibility Visibility
---@return Navigator
function Navigator.new(layout, occupancy, visibility)
	local self = { _layout = layout, _occupancy = occupancy, _visibility = visibility }
	return setmetatable(self, Navigator) --[[@as Navigator]]
end

--- Whether a unit may plan to walk over a tile: floor it knows of
---@param self Navigator
---@param unit Unit
---@param x number Whole
---@param y number
---@return boolean
function Navigator:_isKnownFloor(unit, x, y)
	return self._layout:isWalkable(x, y) and self._visibility:knows(unit, x, y)
end

--- Whether the two are close enough to hit each other, with no wall corner in the way
---@param self Navigator
---@param unit Unit
---@param target Unit|Civilian
---@return boolean
function Navigator:inReach(unit, target)
	local x, y = unit:getPosition():xy()
	local targetX, targetY = target:getPosition():xy()
	local dx, dy = targetX - x, targetY - y

	return dx * dx + dy * dy <= REACH * REACH and self:_isUncut(x, y, targetX, targetY)
end

--- Whether there is no wall corner between two points next to each other
---@param self Navigator
---@param x number
---@param y number
---@param otherX number
---@param otherY number
---@return boolean
function Navigator:_isUncut(x, y, otherX, otherY)
	return self._layout:isWalkable(math.floor(x + 0.5), math.floor(otherY + 0.5))
		and self._layout:isWalkable(math.floor(otherX + 0.5), math.floor(y + 0.5))
end

--- How far it is to walk from a unit to another or to a civilian, ignoring units in the way
---@param self Navigator
---@param unit Unit
---@param other Unit|Civilian
---@param limit number
---@return number? distance Nil if there is no way there within the limit
function Navigator:walkingDistance(unit, other, limit)
	local x, y = unit:getNextTile():xy()
	local otherX, otherY = other:getNextTile():xy()

	-- The straight line check saves searching for paths that could not be short enough
	if (otherX - x) ^ 2 + (otherY - y) ^ 2 > limit * limit then
		return
	end

	local path = Pathfinding.find(unit:getNextTile(), other:getNextTile(), function(tileX, tileY)
		return self:_isKnownFloor(unit, tileX, tileY)
	end)
	if not path then
		return
	end

	local length = 0
	for _, tile in ipairs(path) do
		local tileX, tileY = tile:xy()
		length = length + math.sqrt((tileX - x) ^ 2 + (tileY - y) ^ 2)
		x, y = tileX, tileY
	end

	if length <= limit then
		return length
	end
end

--- The way to a tile over floor the unit knows, ignoring units
---@param self Navigator
---@param unit Unit
---@param tile Vec2
---@return Vec2[]? path
function Navigator:routeTo(unit, tile)
	return Pathfinding.find(unit:getNextTile(), tile, self:_routeFloor(unit))
end

--- The way, as routeTo gives, to whichever tile that will do is the least walk away
---@param self Navigator
---@param unit Unit
---@param extraFor fun(x: number, y: number): number? Nil for a tile that will not do, or else what is added to the walk to it
---@param crosses (fun(x: number, y: number): boolean)? Floor it says no to is gone round
---@return Vec2[]? route
---@return Vec2? goal
function Navigator:routeToNearest(unit, extraFor, crosses)
	local isFloor = self:_routeFloor(unit)
	return Pathfinding.findNearest(unit:getNextTile(), function(x, y)
		return isFloor(x, y) and (not crosses or crosses(x, y))
	end, extraFor)
end

--- The floor a route may cross, units on it or not
---@param self Navigator
---@param unit Unit
---@return fun(x: number, y: number): boolean
function Navigator:_routeFloor(unit)
	return function(x, y)
		return self:_isKnownFloor(unit, x, y) and not self._occupancy:hasCivilianOn(Vec2.new(x, y))
	end
end

--- Sets off along a route, past any on the unit's own side, to the first tile it can stop on
---@param self Navigator
---@param unit Unit With no step under way
---@param route Vec2[]
---@return Vec2? stop The tile it set off for, if it did
---@return Vec2[]? rest The route on from there
---@return Unit? blocker An enemy that is in the way
function Navigator:followRoute(unit, route)
	local passed = {}
	for index, tile in ipairs(route) do
		local enemy = self._occupancy:enemyOn(tile, unit)
		if enemy then
			return nil, nil, enemy
		end

		passed[index] = tile
		if self._occupancy:isFree(tile, unit) then
			unit:follow(passed)
			return tile, { unpack(route, index + 1) }
		end
	end
end

--- Has a unit that has got up where someone else now is step aside to the nearest free tile
---@param self Navigator
---@param unit Unit
function Navigator:stepAside(unit)
	if self._occupancy:isFree(unit:getNextTile(), unit) then
		return
	end

	---@param x number
	---@param y number
	---@return number?
	local function extraFor(x, y)
		return self._occupancy:isFree(Vec2.new(x, y), unit) and 0 or nil
	end

	local route = self:routeToNearest(unit, extraFor)
	if route then
		self:followRoute(unit, route)
	end
end

--- The ways to each free tile a unit could stand on to get at the target, going round other units
---@param self Navigator
---@param unit Unit
---@param target Unit
---@return { tile: Vec2, path: Vec2[] }[]
function Navigator:waysBeside(unit, target)
	local goalX, goalY = target:getNextTile():xy()

	---@param x number
	---@param y number
	---@return boolean
	local function isOpen(x, y)
		return self:_isKnownFloor(unit, x, y) and self._occupancy:isFree(Vec2.new(x, y), unit, target)
	end

	local ways = {}
	for dx = -1, 1 do
		for dy = -1, 1 do
			local x, y = goalX + dx, goalY + dy
			if (dx ~= 0 or dy ~= 0) and isOpen(x, y) and self:_isUncut(x, y, goalX, goalY) then
				local tile = Vec2.new(x, y)
				local path = Pathfinding.find(unit:getNextTile(), tile, isOpen)
				if path then
					table.insert(ways, { tile = tile, path = path })
				end
			end
		end
	end

	return ways
end

--- Sets off along a route that other people are in the way of: past those on the unit's own side,
--- to the first tile it can stop on
---@param self Navigator
---@param unit Unit
---@param target Unit|Civilian
---@return Unit? blocker The enemy that has to be got past first, if one does
function Navigator:_pushThrough(unit, target)
	local goal = target:getNextTile()

	--- Civilians stay where they are, so there is no getting past one
	---@param x number
	---@param y number
	---@return boolean
	local function isPassable(x, y)
		local tile = Vec2.new(x, y)
		return self:_isKnownFloor(unit, x, y) and (tile == goal or not self._occupancy:hasCivilianOn(tile))
	end

	local passed = {}
	for _, tile in ipairs(Pathfinding.find(unit:getNextTile(), goal, isPassable) or {}) do
		if tile == goal then
			return
		end
		local enemy = self._occupancy:enemyOn(tile, unit)
		if enemy then
			return enemy
		end

		table.insert(passed, tile)
		if self._occupancy:isFree(tile, unit, target) then
			unit:follow(passed)
			return
		end
	end
end

--- Starts one step towards the target, going round other units. With no way round them, it walks
--- past its own side, and waits if there is nowhere beyond them to stop.
---@param self Navigator
---@param unit Unit
---@param target Unit|Civilian
---@return Unit? blocker An enemy that is in the only way there
function Navigator:stepTowards(unit, target)
	local goal = target:getNextTile()

	---@param x number
	---@param y number
	---@return boolean
	local function isOpen(x, y)
		return self:_isKnownFloor(unit, x, y) and self._occupancy:isFree(Vec2.new(x, y), unit, target)
	end

	local path = Pathfinding.find(unit:getNextTile(), goal, isOpen)
	if not path then
		return self:_pushThrough(unit, target)
	end

	if path[1] and path[1] ~= goal then
		unit:follow({ path[1] })
	end
end

return Navigator
