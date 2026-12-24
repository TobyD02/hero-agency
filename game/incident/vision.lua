local class = require("core.class")
local LineOfSight = require("core.math.line_of_sight")

--- What can be seen from a tile
---@class View
---@field seen integer[] The floor tiles in sight, each as its index
---@field shown integer[] Those seen and the walls around them
---@field found integer[] All that looking from here discovers: those shown, and the floor the lines of
--- sight cross, which may take in more, with the walls around that

--- What can be seen from where in a layout: everything within range that no wall is in the way of.
--- Walls never change, so each answer is worked out once.
---@class Vision
---@field _layout Layout
---@field _range number In tiles, in a straight line
---@field _width integer
---@field _size integer How many tiles the layout has
---@field _pairs table<integer, boolean> Whether one tile can see another, by both indices
---@field _views table<integer, View> By the index of the tile looked from
local Vision = class()

---@param layout Layout
---@param range number
---@return Vision
function Vision.new(layout, range)
	local width, height = layout:getSize()
	local self = { _layout = layout, _range = range, _width = width, _size = width * height, _pairs = {}, _views = {} }
	return setmetatable(self, Vision) --[[@as Vision]]
end

--- A tile inside the layout as a number, counting along the rows from 1
---@param self Vision
---@param x number Whole, as is y
---@param y number
---@return integer index
function Vision:indexOf(x, y)
	return (y - 1) * self._width + x --[[@as integer]]
end

---@param self Vision
---@param index integer
---@return integer x
---@return integer y
function Vision:tileAt(index)
	return (index - 1) % self._width + 1, math.floor((index - 1) / self._width) + 1
end

---@param self Vision
---@param x integer
---@param y integer
---@param otherX integer
---@param otherY integer
---@param passed fun(x: integer, y: integer)?
---@return boolean
function Vision:_look(x, y, otherX, otherY, passed)
	if (otherX - x) ^ 2 + (otherY - y) ^ 2 > self._range * self._range then
		return false
	end

	return LineOfSight.isClear(x, y, otherX, otherY, function(tileX, tileY)
		return self._layout:isWalkable(tileX, tileY)
	end, passed)
end

--- Whether one floor tile can be seen from another, which is the same the other way round
---@param self Vision
---@param x integer
---@param y integer
---@param otherX integer
---@param otherY integer
---@return boolean
function Vision:canSee(x, y, otherX, otherY)
	local one, two = self:indexOf(x, y), self:indexOf(otherX, otherY)
	local key = math.min(one, two) * self._size + math.max(one, two)
	local known = self._pairs[key]
	if known == nil then
		known = self:_look(x, y, otherX, otherY)
		self._pairs[key] = known
	end

	return known
end

--- Floor tiles and the walls around them, each once
---@param self Vision
---@param floor integer[]
---@return integer[]
function Vision:_withWalls(floor)
	local tiles, taken = {}, {}
	---@param tile integer
	local function take(tile)
		if not taken[tile] then
			taken[tile] = true
			table.insert(tiles, tile)
		end
	end

	for _, index in ipairs(floor) do
		take(index)
		local x, y = self:tileAt(index)
		for otherY = y - 1, y + 1 do
			for otherX = x - 1, x + 1 do
				if not self._layout:isWalkable(otherX, otherY) and not self._layout:isOutside(otherX, otherY) then
					take(self:indexOf(otherX, otherY))
				end
			end
		end
	end

	return tiles
end

--- Everything in sight of a floor tile
---@param self Vision
---@param x integer
---@param y integer
---@return View
function Vision:from(x, y)
	local index = self:indexOf(x, y)
	if self._views[index] then
		return self._views[index]
	end

	local passed, crossed = {}, {}
	local seen = {}
	---@param tileX integer
	---@param tileY integer
	local function cross(tileX, tileY)
		local tile = self:indexOf(tileX, tileY)
		if not crossed[tile] then
			crossed[tile] = true
			table.insert(passed, tile)
		end
	end

	local reach = math.floor(self._range)
	for otherY = y - reach, y + reach do
		for otherX = x - reach, x + reach do
			if self._layout:isWalkable(otherX, otherY) and self:_look(x, y, otherX, otherY, cross) then
				table.insert(seen, self:indexOf(otherX, otherY))
			end
		end
	end

	-- So that there is always a way, over discovered floor, to any that has been seen
	local all = { unpack(seen) }
	for _, tile in ipairs(passed) do
		table.insert(all, tile)
	end
	local view = { seen = seen, shown = self:_withWalls(seen), found = self:_withWalls(all) }
	self._views[index] = view
	return view
end

return Vision
