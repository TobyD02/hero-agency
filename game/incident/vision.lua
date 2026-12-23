local class = require("core.class")
local LineOfSight = require("core.math.line_of_sight")

--- What can be seen from a tile
---@class View
---@field seen integer[] The floor tiles in sight, each as its index
---@field passed integer[] The floor tiles that the lines of sight cross, which may take in more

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

	local view, crossed = { seen = {}, passed = {} }, {}
	---@param tileX integer
	---@param tileY integer
	local function cross(tileX, tileY)
		local tile = self:indexOf(tileX, tileY)
		if not crossed[tile] then
			crossed[tile] = true
			table.insert(view.passed, tile)
		end
	end

	local reach = math.floor(self._range)
	for otherY = y - reach, y + reach do
		for otherX = x - reach, x + reach do
			if self._layout:isWalkable(otherX, otherY) and self:_look(x, y, otherX, otherY, cross) then
				table.insert(view.seen, self:indexOf(otherX, otherY))
			end
		end
	end

	self._views[index] = view
	return view
end

return Vision
