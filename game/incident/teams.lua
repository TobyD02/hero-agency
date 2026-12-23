local config = require("game.config.villains")
local Layout = require("game.incident.layout")
local Log = require("core.log")
local Vec2 = require("core.math.vec2")

--- Gathers a layout's villains into teams, each standing together in a room of its own
local Teams = {}

local VILLAIN_START = "v"
local FLOOR = "."

--- To every tile around one, as walking goes diagonally too
local STEPS = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } }

--- A tile as a table key
---@param tile Vec2
---@return string
local function keyOf(tile)
	local x, y = tile:xy()
	return x .. "," .. y
end

---@param rows string[] Changed in place
---@param tile Vec2
---@param mark string
local function write(rows, tile, mark)
	local x, y = tile:xy()
	local column = x --[[@as integer]]
	rows[y] = rows[y]:sub(1, column - 1) .. mark .. rows[y]:sub(column + 1)
end

--- The tiles from which a hero at a starting tile is within a villain's sight
---@param layout Layout
---@return table<string, boolean>
local function nearStarts(layout)
	local near, edge = {}, {}
	for _, start in ipairs(layout:getStarts()) do
		near[keyOf(start)] = true
		table.insert(edge, start)
	end

	for _ = 1, config.sight do
		local next = {}
		for _, tile in ipairs(edge) do
			local x, y = tile:xy()
			for _, step in ipairs(STEPS) do
				local other = Vec2.new(x + step[1], y + step[2])
				if not near[keyOf(other)] and layout:isWalkable(other:xy()) then
					near[keyOf(other)] = true
					table.insert(next, other)
				end
			end
		end
		edge = next
	end

	return near
end

--- Takes out the villain places, listed by the room each is in
---@param rows string[] Changed in place
---@param layout Layout Made from the rows as they were
---@return Vec2[][] places One list for each room that had any
---@return integer count
local function takePlaces(rows, layout)
	local rooms, byRoom = {}, {}
	local places = layout:getVillainStarts()
	for _, tile in ipairs(places) do
		local room = assert(layout:getRoom(tile:xy()))
		if not byRoom[room] then
			byRoom[room] = {}
			table.insert(rooms, byRoom[room])
		end
		table.insert(byRoom[room], tile)
		write(rows, tile, FLOOR)
	end

	return rooms, #places
end

--- How many are in each team: at least one, and the rest dealt out at random
---@param count integer
---@param teams integer
---@param random RandomInteger
---@return integer[]
local function sizesOf(count, teams, random)
	local sizes = {}
	for index = 1, teams do
		sizes[index] = 1
	end

	for _ = teams + 1, count do
		local open = {}
		for index, size in ipairs(sizes) do
			if size < config.maxTeamSize then
				table.insert(open, index)
			end
		end
		local chosen = open[random(1, #open)]
		sizes[chosen] = sizes[chosen] + 1
	end

	return sizes
end

--- Moves the villain places of a layout together into teams, no more than one to a room. Only rooms
--- which had a place get a team, so the start room and the boss's have none. There are as many
--- villains as there were places, up to the most allowed.
---@param rows string[] Changed in place
---@param cells table<string, integer> Which room has each cell
---@param most integer
---@param random RandomInteger
function Teams.place(rows, cells, most, random)
	local layout = Layout.new(rows, cells)
	local rooms, places = takePlaces(rows, layout)
	local count = math.min(places, most)
	if count == 0 then
		return
	end

	local fewest = math.ceil(count / config.maxTeamSize)
	assert(fewest <= #rooms, "too few rooms for the villains")
	local sizes = sizesOf(count, random(fewest, math.min(#rooms, count)), random)

	local near = nearStarts(layout)
	---@param tile Vec2
	---@return boolean
	local function isAllowed(tile)
		local x, y = tile:xy()
		local column = x --[[@as integer]]
		return rows[y]:sub(column, column) == FLOOR and not near[keyOf(tile)]
	end

	for _, size in ipairs(sizes) do
		local room = table.remove(rooms, random(1, #rooms)) --[[@as Vec2[] ]]
		local anchor = room[random(1, #room)]
		local tiles = layout:getNearest(anchor, size, isAllowed)
		assert(#tiles == size, "no room for a team")
		for _, tile in ipairs(tiles) do
			write(rows, tile, VILLAIN_START)
		end
	end
	Log.debug("Teams placed", { villains = count, teams = #sizes })
end

return Teams
