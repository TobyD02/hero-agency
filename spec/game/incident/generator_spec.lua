local Generator = require("game.incident.generator")
local Vision = require("game.incident.vision")
local incident = require("game.config.incident")
local grid = require("game.incident.room")
local Layout = require("game.incident.layout")
local Pathfinding = require("core.math.pathfinding")
local Random = require("core.random")
local roomSet = require("game.incident.room_set")

--- Enough layouts to meet every room in many places
local SEEDS = 200

--- Any number of rooms, with every villain place filled
---@type MissionSize
local SIZE = { minStops = 1, maxStops = 1, boss = false, minRooms = 3, maxRooms = 6, maxVillains = 1000 }

---@param stopType MissionStopType
---@param seed integer
---@return Layout
---@return GeneratedLayout
local function generate(stopType, seed)
	math.randomseed(seed)
	local generated = Generator.generate(stopType, roomSet, SIZE, math.random)
	return Layout.new(generated.rows), generated
end

--- The tiles walked from one tile to another
---@param layout Layout
---@param from Vec2
---@param to Vec2
---@return integer?
local function stepsBetween(layout, from, to)
	local path = Pathfinding.find(from, to, function(x, y)
		return layout:isWalkable(x, y)
	end)
	return path and #path
end

describe("Generator", function()
	it("has heroes who can reach every floor tile", function()
		for seed = 1, SEEDS do
			local layout = generate("combat", seed)
			local width, height = layout:getSize()

			-- A flood fill, as searching for a path to every tile would be slow
			local start = layout:getStarts()[1]
			local x, y = start:xy()
			local queue, seen = { { x, y } }, { [x .. "," .. y] = true }
			local next = 1
			while queue[next] do
				for _, step in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
					local stepX, stepY = queue[next][1] + step[1], queue[next][2] + step[2]
					if not seen[stepX .. "," .. stepY] and layout:isWalkable(stepX, stepY) then
						seen[stepX .. "," .. stepY] = true
						table.insert(queue, { stepX, stepY })
					end
				end
				next = next + 1
			end

			for tileY = 1, height do
				for tileX = 1, width do
					if layout:isWalkable(tileX, tileY) then
						local where = "seed " .. seed .. " at " .. tileX .. "," .. tileY
						assert.are.equal(true, seen[tileX .. "," .. tileY], where)
					end
				end
			end
		end
	end)

	it("has eight hero places, and places for villains and civilians", function()
		for seed = 1, SEEDS do
			local layout = generate("rescue", seed)

			assert.are.equal(8, #layout:getStarts())
			assert.is_true(#layout:getVillainStarts() >= SIZE.minRooms - 1)
			assert.is_true(#layout:getCivilianStarts() >= SIZE.minRooms - 1)
			assert.is_nil(layout:getBossStart())
		end
	end)

	it("has no villain in sight of a hero's starting tile", function()
		for seed = 1, SEEDS do
			for _, stopType in ipairs({ "combat", "boss" }) do
				local layout = generate(stopType, seed)
				local vision = Vision.new(layout, incident.sightRange)
				local villains = { layout:getBossStart(), unpack(layout:getVillainStarts()) }

				for _, hero in ipairs(layout:getStarts()) do
					local x, y = hero:xy()
					---@cast x integer
					---@cast y integer
					for _, villain in ipairs(villains) do
						assert.are.equal(false, vision:canSee(x, y, villain:xy() --[[@as integer]]), stopType .. " seed " .. seed)
					end
				end
			end
		end
	end)

	it("puts the boss in a room of its own, away from the start", function()
		for seed = 1, SEEDS do
			local layout = generate("boss", seed)
			local boss = assert(layout:getBossStart())
			local bossX, bossY = boss:xy()

			assert.is_true(#layout:getVillainStarts() > 0)
			assert.is_true(stepsBetween(layout, layout:getStarts()[1], boss) > grid.cellHeight)
			for _, villain in ipairs(layout:getVillainStarts()) do
				local x, y = villain:xy()
				local sameCell = math.floor((x - 1) / grid.cellWidth) == math.floor((bossX - 1) / grid.cellWidth)
					and math.floor((y - 1) / grid.cellHeight) == math.floor((bossY - 1) / grid.cellHeight)
				assert.are.equal(false, sameCell, "seed " .. seed)
			end
		end
	end)

	it("adds up the rooms' times for a rescue", function()
		local room = roomSet.ordinary[1]
		local set = { start = roomSet.start, ordinary = { room } }
		math.randomseed(1)

		-- The fewest rooms, then the first of every choice
		local generated = Generator.generate("rescue", set, SIZE, function(min)
			return min
		end)

		assert.are.equal((SIZE.minRooms - 1) * room.time, generated.rescueTime)
	end)

	it("picks how many villains there are from the fewest to the most, with a fewest", function()
		local size = { minStops = 1, maxStops = 1, boss = false, minRooms = 3, maxRooms = 3, minVillains = 1, maxVillains = 2 }
		local found = {}
		for seed = 1, 50 do
			local generated = Generator.generate("combat", roomSet, size, Random.new(seed * 1000003):asFunction())
			local layout = Layout.new(generated.rows, generated.cells)
			found[#layout:getVillainStarts()] = true
		end

		assert.are.same({ true, true }, found)
	end)

	it("has no more villains than the size allows, besides the boss", function()
		local size = { minStops = 1, maxStops = 1, boss = false, minRooms = 6, maxRooms = 6, maxVillains = 3 }

		for seed = 1, SEEDS do
			local generated = Generator.generate("boss", roomSet, size, Random.new(seed):asFunction())
			local layout = Layout.new(generated.rows)

			assert.are.equal(3, #layout:getVillainStarts(), "seed " .. seed)
			assert.is_not_nil(layout:getBossStart())
		end
	end)

	it("makes the same layout from the same seed", function()
		for _, stopType in ipairs({ "combat", "rescue", "boss" }) do
			local first = Generator.generate(stopType, roomSet, SIZE, Random.new(5):asFunction())
			local again = Generator.generate(stopType, roomSet, SIZE, Random.new(5):asFunction())

			assert.are.same(first, again)
		end
	end)

	it("makes different layouts", function()
		local _, first = generate("combat", 1)
		local _, second = generate("combat", 2)

		assert.are_not.same(first.rows, second.rows)
	end)
end)

describe("Generator's teams", function()

	--- The villain places of each cell's room, on layouts of the biggest size
	---@param seed integer
	---@return table<integer, Vec2[]> teams By room
	---@return Layout
	local function teamsOf(seed)
		local generated = Generator.generate("boss", roomSet, { minStops = 1, maxStops = 1, boss = true, minRooms = 5, maxRooms = 6, maxVillains = 12 }, Random.new(seed):asFunction())
		local layout = Layout.new(generated.rows, generated.cells)
		local teams = {}
		for _, tile in ipairs(layout:getVillainStarts()) do
			local room = assert(layout:getRoom(tile:xy()))
			teams[room] = teams[room] or {}
			table.insert(teams[room], tile)
		end

		return teams, layout
	end

	it("are of 1 to 5, standing near each other, away from the start and the boss", function()
		for seed = 1, SEEDS do
			local teams, layout = teamsOf(seed)
			local bossRoom = layout:getRoom(assert(layout:getBossStart()):xy())

			assert.is_nil(teams[1])
			assert.is_nil(teams[bossRoom])
			for _, team in pairs(teams) do
				assert.is_true(#team <= 5)
				for _, tile in ipairs(team) do
					assert.is_true(stepsBetween(layout, team[1], tile) <= grid.cellWidth)
				end
			end
		end
	end)
end)
