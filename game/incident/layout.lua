local class = require("core.class")
local Vec2 = require("core.math.vec2")

--- The walls and starting tiles of an incident. Tiles are counted from (1, 1).
---@class Layout
---@field _width integer
---@field _height integer
---@field _rows string[]
---@field _starts Vec2[]
---@field _villainStarts Vec2[]
---@field _civilianStarts Vec2[]
---@field _bossStart Vec2?
local Layout = class()

local WALL = "#"
local OUTSIDE = " "
local START = "@"
local VILLAIN_START = "v"
local CIVILIAN_START = "c"
local BOSS_START = "B"

---@param rows string[] One string per row: "#" wall, "." floor, "@" floor where a hero starts,
--- "v" floor where a villain starts, "c" floor where a civilian waits in a rescue, "B" floor where
--- the boss starts in the boss incident, " " outside the building
---@return Layout
function Layout.new(rows)
	local starts, villainStarts, civilianStarts = {}, {}, {}
	local bossStart

	for y, row in ipairs(rows) do
		assert(#row == #rows[1], "layout rows differ in length")

		for x = 1, #row do
			local tile = row:sub(x, x)
			if tile == START then
				table.insert(starts, Vec2.new(x, y))
			elseif tile == VILLAIN_START then
				table.insert(villainStarts, Vec2.new(x, y))
			elseif tile == CIVILIAN_START then
				table.insert(civilianStarts, Vec2.new(x, y))
			elseif tile == BOSS_START then
				bossStart = Vec2.new(x, y)
			end
		end
	end

	local self = setmetatable({
		_width = #rows[1],
		_height = #rows,
		_rows = rows,
		_starts = starts,
		_villainStarts = villainStarts,
		_civilianStarts = civilianStarts,
		_bossStart = bossStart,
	}, Layout)
	return self --[[@as Layout]]
end

---@param self Layout
---@return integer width
---@return integer height
function Layout:getSize()
	return self._width, self._height
end

--- Hero starting tiles, in reading order
---@param self Layout
---@return Vec2[]
function Layout:getStarts()
	return self._starts
end

--- Villain starting tiles, in reading order
---@param self Layout
---@return Vec2[]
function Layout:getVillainStarts()
	return self._villainStarts
end

--- Civilian tiles, in reading order
---@param self Layout
---@return Vec2[]
function Layout:getCivilianStarts()
	return self._civilianStarts
end

---@param self Layout
---@return Vec2?
function Layout:getBossStart()
	return self._bossStart
end

--- Whether the tile is floor
---@param self Layout
---@param x number Whole
---@param y number Whole
---@return boolean
function Layout:isWalkable(x, y)
	return not self:isOutside(x, y) and self:_tileAt(x, y) ~= WALL
end

--- Whether the tile is beyond the building's walls, where there is nothing
---@param self Layout
---@param x number Whole
---@param y number Whole
---@return boolean
function Layout:isOutside(x, y)
	return x < 1 or x > self._width or y < 1 or y > self._height or self:_tileAt(x, y) == OUTSIDE
end

---@param self Layout
---@param x number Whole, inside the layout, as is y
---@param y number
---@return string
function Layout:_tileAt(x, y)
	local column = x --[[@as integer]]
	return self._rows[y]:sub(column, column)
end

return Layout
