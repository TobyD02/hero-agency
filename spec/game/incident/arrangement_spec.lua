local Arrangement = require("game.incident.arrangement")
local grid = require("game.incident.room")
local Layout = require("game.incident.layout")

local roomSet = require("game.incident.room_set")

--- The first tile of a doorway along a cell's edge
local DOOR_X = math.floor((grid.cellWidth - grid.doorwayWidth) / 2) + 1
local DOOR_Y = math.floor((grid.cellHeight - grid.doorwayWidth) / 2) + 1

---@param position integer Along an edge, from the start of the room
---@param size integer The cell's length that way
---@param door integer
---@return boolean
local function inDoorway(position, size, door)
	local within = (position - 1) % size + 1
	return within >= door and within < door + grid.doorwayWidth
end

--- A one cell room, all floor inside, with a doorway in each side
---@return Room
local function openRoom()
	local rows = {}
	for y = 1, grid.cellHeight do
		local row = {}
		for x = 1, grid.cellWidth do
			local edgeX = x == 1 or x == grid.cellWidth
			local edgeY = y == 1 or y == grid.cellHeight
			local door = (edgeX and inDoorway(y, grid.cellHeight, DOOR_Y))
				or (edgeY and inDoorway(x, grid.cellWidth, DOOR_X))
			row[x] = (edgeX or edgeY) and not door and "#" or "."
		end
		rows[y] = table.concat(row)
	end

	return { time = 0, rows = rows }
end

describe("Arrangement", function()
	it("opens the doorways asked for and walls up the rest", function()
		local room = openRoom()

		local layout = Layout.new(Arrangement.join({
			{ room = room, column = 1, row = 1 },
			{ room = room, column = 2, row = 1 },
		}, { { column = 1, row = 1, side = "right" } }))

		assert.is_true(layout:isWalkable(grid.cellWidth, DOOR_Y))
		assert.is_true(layout:isWalkable(grid.cellWidth + 1, DOOR_Y))
		assert.is_false(layout:isWalkable(1, DOOR_Y))
		assert.is_false(layout:isWalkable(grid.cellWidth * 2, DOOR_Y))
		assert.is_false(layout:isWalkable(DOOR_X, 1))
		assert.is_false(layout:isWalkable(DOOR_X, grid.cellHeight))
	end)

	it("walls up doorways that face each other unless asked to open them", function()
		local room = openRoom()

		local layout = Layout.new(Arrangement.join({
			{ room = room, column = 1, row = 1 },
			{ room = room, column = 2, row = 1 },
		}, {}))

		assert.is_false(layout:isWalkable(grid.cellWidth, DOOR_Y))
		assert.is_false(layout:isWalkable(grid.cellWidth + 1, DOOR_Y))
	end)

	it("leaves the cells without a room outside", function()
		local room = openRoom()

		local layout = Layout.new(Arrangement.join({
			{ room = room, column = 1, row = 1 },
			{ room = room, column = 2, row = 2 },
		}, {}))

		assert.is_true(layout:isOutside(grid.cellWidth + 1, 1))
		assert.is_false(layout:isOutside(1, 1))
	end)

	it("refuses rooms that overlap", function()
		local room = openRoom()

		assert.has_error(function()
			Arrangement.join({ { room = room, column = 1, row = 1 }, { room = room, column = 1, row = 1 } }, {})
		end)
	end)
end)

describe("Rooms", function()
	local allRooms = {}
	for _, set in ipairs({ roomSet.start, roomSet.ordinary }) do
		for _, room in ipairs(set) do
			table.insert(allRooms, room)
		end
	end

	it("are a whole number of cells, open to the outside only at doorways", function()
		for name, room in ipairs(allRooms) do
			local width, height = #room.rows[1], #room.rows
			assert.are.equal(0, width % grid.cellWidth, name)
			assert.are.equal(0, height % grid.cellHeight, name)
			local layout = Layout.new(room.rows)

			for y = 1, height do
				for x = 1, width do
					if layout:isWalkable(x, y) then
						local atSide = layout:isOutside(x - 1, y) or layout:isOutside(x + 1, y)
						local atEnd = layout:isOutside(x, y - 1) or layout:isOutside(x, y + 1)
						local where = name .. " " .. x .. "," .. y

						if atSide then
							assert.are.equal(true, inDoorway(y, grid.cellHeight, DOOR_Y), where)
							assert.are.equal(".", room.rows[y]:sub(x, x), where)
						end
						if atEnd then
							assert.are.equal(true, inDoorway(x, grid.cellWidth, DOOR_X), where)
							assert.are.equal(".", room.rows[y]:sub(x, x), where)
						end
					end
				end
			end
		end
	end)

	---@param room Room
	---@param place string
	---@return integer
	local function count(room, place)
		local _, found = table.concat(room.rows):gsub(place, "")
		return found
	end

	it("have places for eight heroes in a start room", function()
		for _, room in ipairs(roomSet.start) do
			assert.are.equal(8, count(room, "@"))
			assert.are.equal(0, count(room, "[vcB]"))
		end
	end)

	it("have villain, civilian and boss places in any other room", function()
		for index, room in ipairs(roomSet.ordinary) do
			assert.are.equal(true, count(room, "v") > 0, index)
			assert.are.equal(true, count(room, "c") > 0, index)
			assert.are.equal(1, count(room, "B"), index)
			assert.are.equal(0, count(room, "@"), index)
		end
	end)
end)
