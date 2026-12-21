local grid = require("game.incident.room")

--- Joins rooms placed on a grid of cells into the rows of one layout

---@class RoomPlacement
---@field room Room
---@field column integer The cell its top left corner is in, counted from 1
---@field row integer

--- A way through from a cell to the one next to it
---@class ArrangementDoor
---@field column integer The cell it leads from
---@field row integer
---@field side Side Which edge of the cell it is in

local WALL = "#"
local OUTSIDE = " "
local CELL_WIDTH, CELL_HEIGHT = grid.cellWidth, grid.cellHeight

local Arrangement = {}

--- Copies each room's tiles into one grid
---@param placements RoomPlacement[]
---@return string[][] tiles
---@return table<string, integer> owners Which placement has each cell, keyed "column,row"
local function place(placements)
	local width, height = 0, 0
	for _, placement in ipairs(placements) do
		width = math.max(width, (placement.column - 1) * CELL_WIDTH + #placement.room.rows[1])
		height = math.max(height, (placement.row - 1) * CELL_HEIGHT + #placement.room.rows)
	end

	local tiles, owners = {}, {}
	for y = 1, height do
		tiles[y] = {}
		for x = 1, width do
			tiles[y][x] = OUTSIDE
		end
	end

	for index, placement in ipairs(placements) do
		local left, top = (placement.column - 1) * CELL_WIDTH, (placement.row - 1) * CELL_HEIGHT

		for y, row in ipairs(placement.room.rows) do
			for x = 1, #row do
				local tile = row:sub(x, x)
				if tile ~= OUTSIDE then
					local column = math.floor((left + x - 1) / CELL_WIDTH) + 1
					local cellRow = math.floor((top + y - 1) / CELL_HEIGHT) + 1
					local key = column .. "," .. cellRow
					assert(not owners[key] or owners[key] == index, "rooms overlap")
					owners[key] = index
					tiles[top + y][left + x] = tile
				end
			end
		end
	end

	return tiles, owners
end

---@type table<Side, { column: integer, row: integer }>
local STEPS = {
	left = { column = -1, row = 0 },
	right = { column = 1, row = 0 },
	up = { column = 0, row = -1 },
	down = { column = 0, row = 1 },
}

--- The same for either of the two cells an edge is between
---@param column integer
---@param row integer
---@param otherColumn integer
---@param otherRow integer
---@return string
local function edgeKey(column, row, otherColumn, otherRow)
	local key, otherKey = column .. "," .. row, otherColumn .. "," .. otherRow
	return key < otherKey and key .. ":" .. otherKey or otherKey .. ":" .. key
end

--- The rows of the layout the placed rooms make. A doorway between rooms is walled up unless it is
--- one of those to open and has a doorway facing it. Also says which room has each cell, for
--- Layout.new.
---@param placements RoomPlacement[] Rooms that do not overlap
---@param doors ArrangementDoor[] The ways through to open
---@return string[] rows
---@return table<string, integer> cells The number of the placement in each cell, keyed "column,row"
function Arrangement.join(placements, doors)
	local tiles, owners = place(placements)

	local open = {}
	for _, door in ipairs(doors) do
		local step = STEPS[door.side]
		open[edgeKey(door.column, door.row, door.column + step.column, door.row + step.row)] = true
	end

	---@param x integer
	---@param y integer
	---@return integer column
	---@return integer row
	local function cellOf(x, y)
		return math.floor((x - 1) / CELL_WIDTH) + 1, math.floor((y - 1) / CELL_HEIGHT) + 1
	end

	---@param x integer
	---@param y integer
	---@return integer? placement
	local function ownerOf(x, y)
		local column, row = cellOf(x, y)
		return owners[column .. "," .. row]
	end

	--- Whether floor on one tile would open onto nothing from the other
	---@param x integer
	---@param y integer
	---@param otherX integer
	---@param otherY integer
	---@return boolean
	local function isDeadEnd(x, y, otherX, otherY)
		local other = tiles[otherY] and tiles[otherY][otherX]
		if ownerOf(x, y) == ownerOf(otherX, otherY) then
			return false
		end

		local column, row = cellOf(x, y)
		local shut = not open[edgeKey(column, row, cellOf(otherX, otherY))]
		return shut or not other or other == OUTSIDE or other == WALL
	end

	local rows = {}
	for y, row in ipairs(tiles) do
		local joined = {}
		for x, tile in ipairs(row) do
			local shut = tile ~= OUTSIDE
				and tile ~= WALL
				and (
					isDeadEnd(x, y, x - 1, y)
					or isDeadEnd(x, y, x + 1, y)
					or isDeadEnd(x, y, x, y - 1)
					or isDeadEnd(x, y, x, y + 1)
				)
			joined[x] = shut and WALL or tile
		end
		rows[y] = table.concat(joined)
	end

	return rows, owners
end

return Arrangement
