local class = require("core.class")
local grid = require("game.incident.room")
local Vec2 = require("core.math.vec2")

--- A tile as a table key
---@param tile Vec2
---@return string
local function keyOf(tile)
	local x, y = tile:xy()
	return x .. "," .. y
end

--- The walls, rooms and starting tiles of an incident. Tiles are counted from (1, 1).
---@class Layout
---@field _width integer
---@field _height integer
---@field _rows string[]
---@field _cells table<string, integer>? Which room has each cell. Without it, all is one room.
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

--- To the tiles beside one
local STEPS = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }

---@param rows string[] One string per row: "#" wall, "." floor, "@" floor where a hero starts,
--- "v" floor where a villain starts, "c" floor where a civilian waits in a rescue, "B" floor where
--- the boss starts in the boss incident, " " outside the building
---@param cells table<string, integer>? Which room has each cell of the grid in room.lua, keyed
--- "column,row" from "1,1". Left out, the whole layout is one room.
---@return Layout
function Layout.new(rows, cells)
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
		_cells = cells,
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

--- The number of the room the tile is in
---@param self Layout
---@param x number Whole
---@param y number Whole
---@return integer? room Nil outside the building
function Layout:getRoom(x, y)
	if self:isOutside(x, y) then
		return
	end
	if not self._cells then
		return 1
	end

	local column = math.floor((x - 1) / grid.cellWidth) + 1
	local row = math.floor((y - 1) / grid.cellHeight) + 1
	return self._cells[column .. "," .. row]
end

--- The floor tiles of a room, in reading order
---@param self Layout
---@param room integer
---@return Vec2[]
function Layout:getFloor(room)
	local floor = {}

	for y = 1, self._height do
		for x = 1, self._width do
			if self:isWalkable(x, y) and self:getRoom(x, y) == room then
				table.insert(floor, Vec2.new(x, y))
			end
		end
	end

	return floor
end

--- The tile and those nearest it on foot, in the same room, nearest first
---@param self Layout
---@param tile Vec2 Floor
---@param count integer
---@param isAllowed (fun(tile: Vec2): boolean)? Tiles that are not are walked through but left out
---@return Vec2[] tiles Fewer than asked for if the room has no more
function Layout:getNearest(tile, count, isAllowed)
	local room = self:getRoom(tile:xy())
	local queue, seen, found = { tile }, { [keyOf(tile)] = true }, {}
	local index = 1

	while queue[index] and #found < count do
		local current = queue[index]
		if not isAllowed or isAllowed(current) then
			table.insert(found, current)
		end

		local x, y = current:xy()
		for _, step in ipairs(STEPS) do
			local next = Vec2.new(x + step[1], y + step[2])
			local nextX, nextY = next:xy()
			if not seen[keyOf(next)] and self:isWalkable(nextX, nextY) and self:getRoom(nextX, nextY) == room then
				seen[keyOf(next)] = true
				table.insert(queue, next)
			end
		end
		index = index + 1
	end

	return found
end

--- The rooms that can be walked into straight from this one
---@param self Layout
---@param room integer
---@return table<integer, boolean>
function Layout:getNeighbours(room)
	local neighbours = {}

	for y = 1, self._height do
		for x = 1, self._width do
			if self:isWalkable(x, y) and self:getRoom(x, y) == room then
				for _, step in ipairs(STEPS) do
					local otherX, otherY = x + step[1], y + step[2]
					local other = self:isWalkable(otherX, otherY) and self:getRoom(otherX, otherY)

					if other and other ~= room then
						neighbours[other] = true
					end
				end
			end
		end
	end

	return neighbours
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
