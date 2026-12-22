local class = require("core.class")
local config = require("game.config.incident")

--- Which side of a friend to treat them from: the one away from the enemies
---@class SafeSide
---@field _navigator Navigator
local SafeSide = class()

---@param navigator Navigator
---@return SafeSide
function SafeSide.new(navigator)
	return setmetatable({ _navigator = navigator }, SafeSide) --[[@as SafeSide]]
end

--- How much a tile is crowded by enemies: nothing with none near
---@param tile Vec2
---@param enemies Unit[]
---@return number
local function exposure(tile, enemies)
	local x, y = tile:xy()
	local total = 0
	for _, enemy in ipairs(enemies) do
		if enemy:isAlive() then
			local enemyX, enemyY = enemy:getNextTile():xy()
			local distance = math.sqrt((enemyX - x) ^ 2 + (enemyY - y) ^ 2)
			total = total + math.max(0, config.treatClearance - distance)
		end
	end

	return total
end

--- Starts a step towards the least exposed tile beside the friend. One already in reach moves only
--- for a clearly better one.
---@param self SafeSide
---@param unit Unit
---@param friend Unit
---@param enemies Unit[]
---@return boolean found Whether there is nothing better to do than this: it set off, or is well placed
function SafeSide:approach(unit, friend, enemies)
	local inReach = self._navigator:inReach(unit, friend)
	-- How little another side would have to be crowded to be worth moving to
	local bestScore = inReach and exposure(unit:getNextTile(), enemies) - config.treatSideMargin or math.huge
	-- None can be, so there is no need to look for the ways there
	if bestScore <= 0 then
		return true
	end

	local ways = self._navigator:waysBeside(unit, friend)
	local nearest = math.huge
	for _, way in ipairs(ways) do
		nearest = math.min(nearest, #way.path)
	end

	local best
	for _, way in ipairs(ways) do
		local score = exposure(way.tile, enemies)
		local closer = best and score == bestScore and #way.path < #best.path
		if #way.path <= nearest + config.treatDetour and (score < bestScore or closer) then
			best, bestScore = way, score
		end
	end

	if best and best.path[1] then
		unit:follow({ best.path[1] })
	end

	return best ~= nil or inReach
end

return SafeSide
