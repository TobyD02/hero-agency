local class = require("core.class")
local Log = require("core.log")

--- Going to where an enemy out of sight was last seen, and knowing when to give up
---@class Pursuit
---@field _navigator Navigator
---@field _occupancy Occupancy
local Pursuit = class()

--- As near as the tile can be got to when someone else is on it: any of the eight neighbours
local BESIDE = 1.5

---@param navigator Navigator
---@param occupancy Occupancy
---@return Pursuit
function Pursuit.new(navigator, occupancy)
	local self = { _navigator = navigator, _occupancy = occupancy }
	return setmetatable(self, Pursuit) --[[@as Pursuit]]
end

--- Whether an enemy is one of those given
---@param enemies Unit[]
---@param enemy Unit
---@return boolean
function Pursuit.isAmong(enemies, enemy)
	for _, other in ipairs(enemies) do
		if other == enemy then
			return true
		end
	end

	return false
end

--- Whether the unit has got to the tile, or next to it with someone else on it
---@param self Pursuit
---@param unit Unit
---@param spot Vec2
---@return boolean
function Pursuit:_hasArrived(unit, spot)
	if unit:getPath()[1] then
		return false
	end

	local x, y = unit:getPosition():xy()
	local spotX, spotY = spot:xy()
	local dx, dy = spotX - x, spotY - y
	if dx == 0 and dy == 0 then
		return true
	end

	return dx * dx + dy * dy <= BESIDE * BESIDE and not self._occupancy:isFree(spot, unit)
end

--- Whether there is nothing left to go on for an enemy: they are out of sight, and the team does not
--- remember where they were. Arriving there with them still unseen is what drops the memory.
---@param self Pursuit
---@param unit Unit
---@param target Unit
---@param enemies Unit[] Those it can see
---@return boolean
function Pursuit:isLost(unit, target, enemies)
	if Pursuit.isAmong(enemies, target) then
		return false
	end

	local chase = unit:getChase()
	local spot = chase:lastSeen(target)
	if spot and self:_hasArrived(unit, spot) then
		chase:forget(target)
		return true
	end

	return spot == nil
end

--- Sets off towards where an enemy was last seen, past any on the unit's own side. The way is worked
--- out once and then kept, as the place does not move. With no way there the memory is dropped.
---@param self Pursuit
---@param unit Unit With no step under way
---@param target Unit
---@return Unit? blocker An enemy that is in the way
function Pursuit:go(unit, target)
	local chase = unit:getChase()
	local spot = chase:lastSeen(target)
	if not spot then
		return
	end

	local from = unit:getNextTile()
	local route = chase:getRoute(from, spot) or self._navigator:routeTo(unit, spot) or {}

	local passed = {}
	for index, tile in ipairs(route) do
		local enemy = self._occupancy:enemyOn(tile, unit)
		if enemy then
			chase:keepRoute(route, from, spot)
			return enemy
		end

		passed[index] = tile
		if self._occupancy:isFree(tile, unit) then
			unit:follow(passed)
			chase:keepRoute({ unpack(route, index + 1) }, tile, spot)
			return
		end
	end

	chase:forget(target)
	Log.debug("Cannot get there", { unit = unit:getName(), target = target:getName() })
end

return Pursuit
