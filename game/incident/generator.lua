local Arrangement = require("game.incident.arrangement")
local grid = require("game.incident.room")
local Log = require("core.log")

--- Makes a random layout: rooms joined at their doorways in a branching tree, growing from a start
--- room

---@class GeneratedLayout
---@field rows string[] As Layout.new reads them
---@field cells table<string, integer> Which room has each cell, as Layout.new reads it. The start
--- room is number 1.
---@field rescueTime integer Seconds, the rooms' times added together

---@alias Side "left"|"right"|"up"|"down"

--- A doorway of a room, in cells counted from 0 at its top left
---@class Doorway
---@field column integer
---@field row integer
---@field side Side

---@class Placed : RoomPlacement
---@field depth integer Rooms walked through from the start to reach it

--- Where a room can be added: the doorway it is reached through, and the cell its top left goes in
---@class Fit
---@field parent Placed
---@field door ArrangementDoor
---@field column integer
---@field row integer

local CELL_WIDTH, CELL_HEIGHT = grid.cellWidth, grid.cellHeight

--- The first tile of a doorway along a cell's edge
local DOOR_X = math.floor((CELL_WIDTH - grid.doorwayWidth) / 2) + 1
local DOOR_Y = math.floor((CELL_HEIGHT - grid.doorwayWidth) / 2) + 1

---@type Side[]
local SIDES = { "left", "right", "up", "down" }

--- Each side's step to the next cell, the side that faces it, and a tile of its doorway in the cell
---@type table<Side, { column: integer, row: integer, opposite: Side, x: integer, y: integer }>
local SIDE = {
	left = { column = -1, row = 0, opposite = "right", x = 1, y = DOOR_Y },
	right = { column = 1, row = 0, opposite = "left", x = CELL_WIDTH, y = DOOR_Y },
	up = { column = 0, row = -1, opposite = "down", x = DOOR_X, y = 1 },
	down = { column = 0, row = 1, opposite = "up", x = DOOR_X, y = CELL_HEIGHT },
}

local Generator = {}

---@param column integer
---@param row integer
---@return string
local function keyOf(column, row)
	return column .. "," .. row
end

--- The cells the room covers, counted from 0. A cell that is all outside is not one of them.
---@param room Room
---@return { column: integer, row: integer }[]
local function cellsOf(room)
	local cells = {}
	for row = 0, #room.rows / CELL_HEIGHT - 1 do
		for column = 0, #room.rows[1] / CELL_WIDTH - 1 do
			for y = 1, CELL_HEIGHT do
				local line = room.rows[row * CELL_HEIGHT + y]
				if line:sub(column * CELL_WIDTH + 1, (column + 1) * CELL_WIDTH):find("[^ ]") then
					table.insert(cells, { column = column, row = row })
					break
				end
			end
		end
	end

	return cells
end

--- The doorways in the room's outer edges
---@param room Room
---@return Doorway[]
function Generator.doorwaysOf(room)
	local cells, covered = cellsOf(room), {}
	for _, cell in ipairs(cells) do
		covered[keyOf(cell.column, cell.row)] = true
	end

	local doorways = {}
	for _, cell in ipairs(cells) do
		for _, name in ipairs(SIDES) do
			local side = SIDE[name]
			local x, y = cell.column * CELL_WIDTH + side.x, cell.row * CELL_HEIGHT + side.y
			local tile = room.rows[y]:sub(x, x)

			if not covered[keyOf(cell.column + side.column, cell.row + side.row)] and tile ~= "#" and tile ~= " " then
				table.insert(doorways, { column = cell.column, row = cell.row, side = name })
			end
		end
	end

	return doorways
end

--- Every way of adding the room to those placed without it overlapping one of them
---@param room Room
---@param placed Placed[] The start room first
---@param taken table<string, boolean> The cells already covered
---@return Fit[]
local function fitsFor(room, placed, taken)
	local fits = {}
	local cells, entrances = cellsOf(room), Generator.doorwaysOf(room)

	for index, parent in ipairs(placed) do
		-- One room leads on from the start, which leaves the heroes at an end
		local exits = (index > 1 or #placed == 1) and Generator.doorwaysOf(parent.room) or {}

		for _, exit in ipairs(exits) do
			local step = SIDE[exit.side]
			local column, row = parent.column + exit.column, parent.row + exit.row

			for _, entrance in ipairs(entrances) do
				if entrance.side == step.opposite then
					local left = column + step.column - entrance.column
					local top = row + step.row - entrance.row
					local free = true
					for _, cell in ipairs(cells) do
						free = free and not taken[keyOf(left + cell.column, top + cell.row)]
					end

					if free then
						local door = { column = column, row = row, side = exit.side }
						table.insert(fits, { parent = parent, door = door, column = left, row = top })
					end
				end
			end
		end
	end

	return fits
end

---@param placed Placed[]
---@param taken table<string, boolean>
---@param placement Placed
local function add(placed, taken, placement)
	table.insert(placed, placement)
	for _, cell in ipairs(cellsOf(placement.room)) do
		taken[keyOf(placement.column + cell.column, placement.row + cell.row)] = true
	end
end

--- Adds one more room, of a kind not used yet if any of those fits
---@param rooms Room[]
---@param placed Placed[]
---@param taken table<string, boolean>
---@param doors ArrangementDoor[]
---@param random RandomInteger
local function grow(rooms, placed, taken, doors, random)
	local used = {}
	for _, placement in ipairs(placed) do
		used[placement.room] = true
	end

	local fresh, repeated = {}, {}
	for _, room in ipairs(rooms) do
		local fits = fitsFor(room, placed, taken)
		if #fits > 0 then
			table.insert(used[room] and repeated or fresh, { room = room, fits = fits })
		end
	end

	local choices = #fresh > 0 and fresh or repeated
	assert(#choices > 0, "no room fits the layout")
	local choice = choices[random(1, #choices)]
	local fit = choice.fits[random(1, #choice.fits)]

	add(placed, taken, { room = choice.room, column = fit.column, row = fit.row, depth = fit.parent.depth + 1 })
	table.insert(doors, fit.door)
end

--- One of the rooms the most doorways away from the start
---@param placed Placed[]
---@param random RandomInteger
---@return Placed
local function furthest(placed, random)
	local found, depth = {}, 0
	for _, placement in ipairs(placed) do
		if placement.depth > depth then
			found, depth = {}, placement.depth
		end
		if placement.depth == depth then
			table.insert(found, placement)
		end
	end

	return found[random(1, #found)]
end

--- The room with some of its places turned into plain floor
---@param room Room
---@param places string A pattern matching the places to remove
---@return Room
local function without(room, places)
	local rows = {}
	for index, row in ipairs(room.rows) do
		rows[index] = row:gsub(places, ".")
	end

	return { time = room.time, rows = rows }
end

--- Cells are counted from 1, so shifts everything to start there
---@param placed Placed[]
---@param doors ArrangementDoor[]
local function moveToOrigin(placed, doors)
	local left, top = math.huge, math.huge
	for _, placement in ipairs(placed) do
		left, top = math.min(left, placement.column), math.min(top, placement.row)
	end

	for _, list in ipairs({ placed, doors }) do
		for _, item in ipairs(list) do
			item.column, item.row = item.column - left + 1, item.row - top + 1
		end
	end
end

--- Turns villain places into floor, picked at random, until no more than `most` are left
---@param rows string[] Changed in place
---@param most integer
---@param random RandomInteger
local function limitVillains(rows, most, random)
	local places = {}
	for y, row in ipairs(rows) do
		for x in row:gmatch("()v") do
			table.insert(places, { x = x, y = y })
		end
	end

	while #places > most do
		local place = table.remove(places, random(1, #places)) --[[@as { x: integer, y: integer }]]
		local row = rows[place.y]
		rows[place.y] = row:sub(1, place.x - 1) .. "." .. row:sub(place.x + 1)
	end
end

--- The boss incident has the boss in the room furthest from the start, in place of that room's
--- villains. No other layout has a boss place.
---@param stopType MissionStopType
---@param rooms RoomSet
---@param size MissionSize How many rooms and villains
---@param random RandomInteger
---@return GeneratedLayout
function Generator.generate(stopType, rooms, size, random)
	local placed, taken, doors = {}, {}, {}
	add(placed, taken, { room = rooms.start[random(1, #rooms.start)], column = 0, row = 0, depth = 0 })

	for _ = 2, random(size.minRooms, size.maxRooms) do
		grow(rooms.ordinary, placed, taken, doors, random)
	end

	local bossRoom = stopType == "boss" and furthest(placed, random)
	local rescueTime = 0
	for _, placement in ipairs(placed) do
		rescueTime = rescueTime + placement.room.time
		placement.room = without(placement.room, placement == bossRoom and "v" or "B")
	end

	moveToOrigin(placed, doors)
	Log.debug("Layout generated", { rooms = #placed, rescueTime = rescueTime })

	local rows, cells = Arrangement.join(placed, doors)
	limitVillains(rows, size.maxVillains, random)
	return { rows = rows, cells = cells, rescueTime = rescueTime }
end

return Generator
