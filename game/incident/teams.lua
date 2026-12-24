local config = require("game.config.villains")
local incident = require("game.config.incident")
local Layout = require("game.incident.layout")
local Log = require("core.log")
local Vision = require("game.incident.vision")

--- Gathers a layout's villains into teams, each standing together in a room of its own
local Teams = {}

local VILLAIN_START = "v"
local FLOOR = "."

---@param rows string[] Changed in place
---@param tile Vec2
---@param mark string
local function write(rows, tile, mark)
	local x, y = tile:xy()
	local column = x --[[@as integer]]
	rows[y] = rows[y]:sub(1, column - 1) .. mark .. rows[y]:sub(column + 1)
end

--- The tiles in sight of a hero's starting tile, which are those that can see one
---@param layout Layout
---@return table<integer, boolean> tiles By index
---@return Vision
local function inSightOfStarts(layout)
	local vision = Vision.new(layout, incident.sightRange)
	local seen = {}
	for _, start in ipairs(layout:getStarts()) do
		local x, y = start:xy()
		for _, index in ipairs(vision:from(x --[[@as integer]], y --[[@as integer]]).seen) do
			seen[index] = true
		end
	end

	return seen, vision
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

	local seen, vision = inSightOfStarts(layout)
	---@param tile Vec2
	---@return boolean
	local function isAllowed(tile)
		local x, y = tile:xy()
		local column = x --[[@as integer]]
		return rows[y]:sub(column, column) == FLOOR and not seen[vision:indexOf(column, y --[[@as integer]])]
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
