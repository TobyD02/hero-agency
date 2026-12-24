local Shapes = require("game.agency.map_shapes")

--- Many small blocks, a main road, a school, a square and a railway. The neighbourhood is in the
--- middle, where its main street is a stretch of the main road.

local WIDTH, HEIGHT = 800, 400

local mainRoad = Shapes.curve({ -20, 186, 140, 204, 300, 209, 400, 214, 500, 209, 650, 214, 820, 236 })
local otherRoads = {
	Shapes.curve({ 236, -20, 250, 90, 244, 208, 214, 310, 196, 420 }),
	Shapes.curve({ 540, -20, 556, 100, 600, 210, 612, 300, 660, 420 }),
}
local railway = Shapes.curve({ -20, 362, 160, 340, 340, 318, 520, 300, 680, 286, 820, 280 })
local roads = { mainRoad, unpack(otherRoads) }

local school = { x = 160, y = 112, halfWidth = 56, halfHeight = 40 }
local square = { x = 510, y = 172, halfWidth = 27, halfHeight = 22 }
--- The neighbourhood's park is the last of these
local parks = {
	Shapes.curve({ 640, 44, 716, 30, 764, 66, 748, 122, 676, 128, 634, 96 }, true),
	Shapes.curve({ 40, 252, 108, 240, 134, 282, 96, 318, 36, 308 }, true),
	Shapes.curve({ 330, 30, 380, 24, 396, 62, 350, 78 }, true),
	Shapes.box(421, 233, 40, 27),
}

local random = Shapes.random(4421)

--- The streets between the blocks, as lines across and down that bend a little
---@type number[][]
local streets = {}
for _, x in ipairs({ -4, 42, 92, 140, 190, 296, 344, 396, 450, 500, 550, 650, 700, 750, 806 }) do
	local line = {}
	for y = -20, HEIGHT + 20, 55 do
		-- Straight where the neighbourhood's two side streets are
		local bend = (x == 344 or x == 450) and 2 or 7
		table.insert(line, x + random(-bend, bend))
		table.insert(line, y)
	end
	table.insert(streets, Shapes.curve(line))
end
for _, y in ipairs({ -2, 36, 74, 112, 150, 174, 250, 282, 372, 404 }) do
	local line = {}
	for x = -20, WIDTH + 20, 70 do
		table.insert(line, x)
		table.insert(line, y + random(-5, 5) + math.sin(x / 190) * 6)
	end
	table.insert(streets, Shapes.curve(line))
end

---@param x number
---@param y number
---@param place { x: number, y: number, halfWidth: number, halfHeight: number }
---@param margin number
---@return boolean
local function isIn(x, y, place, margin)
	return math.abs(x - place.x) < place.halfWidth + margin and math.abs(y - place.y) < place.halfHeight + margin
end

--- Whether there is room for a building here
---@param x number
---@param y number
---@return boolean
local function isFree(x, y)
	if Shapes.distance(streets, x, y) < 5.5 or Shapes.distance(roads, x, y) < 10 then
		return false
	end
	if Shapes.distance({ railway }, x, y) < 12 or isIn(x, y, school, 4) or isIn(x, y, square, 4) then
		return false
	end
	for _, park in ipairs(parks) do
		if Shapes.contains(park, x, y) or Shapes.distance({ park }, x, y) < 5 then
			return false
		end
	end
	return true
end

local houses, palerHouses, trees = {}, {}, {}
for y = 6, HEIGHT, 9.5 do
	for x = 6, WIDTH, 10 do
		local hx, hy = x + random(-1, 1), y + random(-1, 1)
		if isFree(hx, hy) then
			if random(0, 1) < 0.8 then
				local list = random(0, 1) < 0.25 and palerHouses or houses
				table.insert(list, Shapes.box(hx, hy, random(6, 8.5), random(5, 7)))
			elseif random(0, 1) < 0.6 then
				table.insert(trees, { x = hx, y = hy, size = random(2.5, 4) })
			end
		end
	end
end
for _, park in ipairs(parks) do
	for y = 20, HEIGHT, 11 do
		for x = 20, WIDTH, 12 do
			local tx, ty = x + random(-4, 4), y + random(-4, 4)
			if Shapes.contains(park, tx, ty) and Shapes.distance({ park }, tx, ty) > 4 and random(0, 1) < 0.6 then
				table.insert(trees, { x = tx, y = ty, size = random(3, 5) })
			end
		end
	end
end

---@type AreaMap
return {
	name = "The District",
	width = WIDTH,
	height = HEIGHT,
	land = { Shapes.points({ 0, 0, WIDTH, 0, WIDTH, HEIGHT, 0, HEIGHT }) },
	previous = { x = 300, y = 150, width = 200, height = 100 },
	layers = {
		{ kind = "urban", areas = { Shapes.box(WIDTH / 2, HEIGHT / 2, WIDTH, HEIGHT) } },
		{ kind = "park", areas = parks },
		{ kind = "lane", paths = streets },
		{ kind = "building", areas = houses },
		{ kind = "paleBuilding", areas = palerHouses },
		{
			kind = "playingField",
			areas = { Shapes.box(school.x, school.y, school.halfWidth * 2, school.halfHeight * 2) },
		},
		{ kind = "track", paths = { Shapes.blob(random, 142, 112, 26, 30, 0, 16) } },
		{
			kind = "publicBuilding",
			areas = { Shapes.box(199, 112, 22, 66), Shapes.box(180, 84, 20, 12), Shapes.box(180, 140, 20, 12) },
		},
		{ kind = "square", areas = { Shapes.box(square.x, square.y, square.halfWidth * 2, square.halfHeight * 2) } },
		{ kind = "fountain", spots = { { x = square.x, y = square.y, size = 7 } } },
		{ kind = "road", paths = roads },
		{ kind = "railway", paths = { railway } },
		{ kind = "publicBuilding", areas = { Shapes.box(478, 292, 46, 11, -0.11) } },
		{ kind = "tree", spots = trees },
	},
}
