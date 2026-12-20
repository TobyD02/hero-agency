local class = require("core.class")
local Vec2 = require("core.math.vec2")

--- The walls and hero starting tiles of an incident. Tiles are counted from (1, 1).
---@class Layout
---@field _width integer
---@field _height integer
---@field _rows string[]
---@field _starts Vec2[]
local Layout = class()

local WALL = "#"
local START = "@"

---@param rows string[] One string per row: "#" wall, "." floor, "@" floor where a hero starts
---@return Layout
function Layout.new(rows)
	local starts = {}

	for y, row in ipairs(rows) do
		assert(#row == #rows[1], "layout rows differ in length")

		for x = 1, #row do
			if row:sub(x, x) == START then
				table.insert(starts, Vec2.new(x, y))
			end
		end
	end

	local self = setmetatable({ _width = #rows[1], _height = #rows, _rows = rows, _starts = starts }, Layout)
	return self --[[@as Layout]]
end

---@param self Layout
---@return integer width
---@return integer height
function Layout:getSize()
	return self._width, self._height
end

--- Starting tiles, in reading order
---@param self Layout
---@return Vec2[]
function Layout:getStarts()
	return self._starts
end

--- Whether the tile is inside the layout and not a wall
---@param self Layout
---@param x number Whole
---@param y number Whole
---@return boolean
function Layout:isWalkable(x, y)
	if x < 1 or x > self._width or y < 1 or y > self._height then
		return false
	end

	local column = x --[[@as integer]]
	return self._rows[y]:sub(column, column) ~= WALL
end

return Layout
