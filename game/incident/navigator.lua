local class = require("core.class")
local Pathfinding = require("core.math.pathfinding")
local Vec2 = require("core.math.vec2")

--- How units get at each other: walking distances, steps and reach
---@class Navigator
---@field _layout Layout
---@field _occupancy Occupancy
local Navigator = class()

--- Far enough to hit any of the eight neighbouring tiles
local REACH = 1.5

---@param layout Layout
---@param occupancy Occupancy
---@return Navigator
function Navigator.new(layout, occupancy)
	return setmetatable({ _layout = layout, _occupancy = occupancy }, Navigator) --[[@as Navigator]]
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

	return dx * dx + dy * dy <= REACH * REACH
		and self._layout:isWalkable(math.floor(x + 0.5), math.floor(targetY + 0.5))
		and self._layout:isWalkable(math.floor(targetX + 0.5), math.floor(y + 0.5))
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
		return self._layout:isWalkable(tileX, tileY)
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

--- Starts one step towards the target, going round other units. The unit waits if it is shut out.
---@param self Navigator
---@param unit Unit
---@param target Unit|Civilian
function Navigator:stepTowards(unit, target)
	local goal = target:getNextTile()

	---@param x number
	---@param y number
	---@return boolean
	local function isOpen(x, y)
		return self._layout:isWalkable(x, y) and self._occupancy:isFree(Vec2.new(x, y), unit, target)
	end

	local path = Pathfinding.find(unit:getNextTile(), goal, isOpen)

	if path and path[1] and path[1] ~= goal then
		unit:follow({ path[1] })
	end
end

return Navigator
