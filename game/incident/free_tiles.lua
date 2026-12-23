local class = require("core.class")
local Vec2 = require("core.math.vec2")

--- Where the player can send a hero: floor they know of with nobody there or bound for it
---@class FreeTiles
---@field _layout Layout
---@field _occupancy Occupancy
---@field _visibility Visibility
local FreeTiles = class()

---@param layout Layout
---@param occupancy Occupancy
---@param visibility Visibility
---@return FreeTiles
function FreeTiles.new(layout, occupancy, visibility)
	local self = { _layout = layout, _occupancy = occupancy, _visibility = visibility }
	return setmetatable(self, FreeTiles) --[[@as FreeTiles]]
end

--- Whether the player knows a tile to be floor
---@param self FreeTiles
---@param x number Whole
---@param y number
---@return boolean
function FreeTiles:isKnownFloor(x, y)
	return self._visibility:isDiscovered(x, y) and self._layout:isWalkable(x, y)
end

--- Whether the player knows a tile to be taken by someone other than those left out. A villain out of
--- sight is no reason to refuse, which would give them away.
---@param self FreeTiles
---@param tile Vec2
---@param leftOut Unit[]
---@return boolean
function FreeTiles:isTaken(tile, leftOut)
	return self._occupancy:isTaken(tile, leftOut, function(unit)
		return self._visibility:isShown(unit)
	end)
end

--- Up to `count` free tiles, the nearest to `tile` by walking first, starting with itself
---@param self FreeTiles
---@param tile Vec2
---@param count integer
---@param leftOut Unit[] Units that are not in the way
---@param anyUnits boolean? Whether no unit is in the way, for a move that starts later
---@return Vec2[]
function FreeTiles:around(tile, count, leftOut, anyUnits)
	local free = {}
	local queue = { tile }
	local seen = {}
	local next = 1

	while queue[next] and #free < count do
		local current = queue[next] --[[@as Vec2]]
		local x, y = current:xy()
		next = next + 1

		local taken
		if anyUnits then
			taken = self._occupancy:hasCivilianOn(current)
		else
			taken = self:isTaken(current, leftOut)
		end
		if not taken then
			table.insert(free, current)
		end

		for _, step in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
			local stepX, stepY = x + step[1], y + step[2]
			local key = stepX .. "," .. stepY

			if not seen[key] and self:isKnownFloor(stepX, stepY) and Vec2.new(stepX, stepY) ~= tile then
				seen[key] = true
				table.insert(queue, Vec2.new(stepX, stepY))
			end
		end
	end

	return free
end

return FreeTiles
