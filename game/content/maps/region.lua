local Shapes = require("game.agency.map_shapes")

--- A city as one built-up patch in the middle, towns, fields, woods, hills and the roads joining
--- them. The river is the city's.

local WIDTH, HEIGHT = 800, 400

local random = Shapes.random(5190)

local river = Shapes.curve({
	-20,
	306,
	90,
	268,
	190,
	252,
	264,
	228,
	320,
	222,
	390,
	208,
	428,
	203,
	452,
	176,
	492,
	150,
	540,
	122,
	580,
	78,
	660,
	52,
	710,
	-20,
})

local city = { x = 400, y = 190, halfWidth = 112, halfHeight = 62 }
local towns = {
	{ x = 108, y = 92, size = 25 },
	{ x = 262, y = 62, size = 17 },
	{ x = 676, y = 142, size = 28 },
	{ x = 648, y = 312, size = 21 },
	{ x = 468, y = 344, size = 17 },
	{ x = 188, y = 326, size = 24 },
	{ x = 86, y = 198, size = 13 },
	{ x = 756, y = 232, size = 12 },
	{ x = 548, y = 46, size = 13 },
}
local mainRoads = {
	Shapes.curve({ -20, 60, 108, 92, 230, 138, 400, 192, 540, 176, 676, 142, 820, 96 }),
	Shapes.curve({ 188, 326, 270, 270, 400, 192, 500, 262, 648, 312, 820, 356 }),
	Shapes.curve({ 468, 420, 468, 344, 430, 274, 400, 192, 360, 98, 376, -20 }),
}
local lanes = {
	Shapes.curve({ 108, 92, 184, 60, 262, 62, 360, 98 }),
	Shapes.curve({ 108, 92, 86, 198, 120, 270, 188, 326, 330, 362, 468, 344, 560, 352, 648, 312 }),
	Shapes.curve({ 648, 312, 756, 232, 676, 142, 624, 66, 548, 46, 480, 74, 360, 98 }),
	Shapes.curve({ 86, 198, 220, 200, 320, 196 }),
}
--- Round the city, where its own ring road is
local ringRoad = Shapes.blob(random, 400, 190, 62, 34, 0.02, 12)
table.insert(ringRoad, ringRoad[1])
table.insert(ringRoad, ringRoad[2])
local roads = { ringRoad }
for _, list in ipairs({ mainRoads, lanes }) do
	for _, road in ipairs(list) do
		table.insert(roads, road)
	end
end

local woods = {
	{ x = 180, y = 150, halfWidth = 46, halfHeight = 30 },
	{ x = 320, y = 310, halfWidth = 50, halfHeight = 24 },
	{ x = 560, y = 232, halfWidth = 40, halfHeight = 28 },
	{ x = 30, y = 370, halfWidth = 70, halfHeight = 36 },
	{ x = 300, y = 8, halfWidth = 50, halfHeight = 30 },
	{ x = 730, y = 392, halfWidth = 56, halfHeight = 30 },
}
local hills = {
	{ x = 710, y = 40, halfWidth = 104, halfHeight = 66 },
	{ x = 48, y = 134, halfWidth = 68, halfHeight = 46 },
	{ x = 580, y = 390, halfWidth = 66, halfHeight = 40 },
}

--- Fields meet at corners that are shared, so that they leave no gaps
local FIELD_WIDTH, FIELD_HEIGHT = 32, 25
local corners = {}
for row = 0, math.ceil(HEIGHT / FIELD_HEIGHT) do
	corners[row] = {}
	for column = 0, math.ceil(WIDTH / FIELD_WIDTH) do
		corners[row][column] = {
			column * FIELD_WIDTH + random(-10, 10),
			row * FIELD_HEIGHT + random(-8, 8),
		}
	end
end
local fields = { {}, {}, {} }
for row = 1, #corners do
	for column = 1, #corners[row] do
		local shade = math.floor(random(0, 4.99))
		if fields[shade] then
			local a, b = corners[row - 1][column - 1], corners[row - 1][column]
			local c, d = corners[row][column], corners[row][column - 1]
			table.insert(fields[shade], { a[1], a[2], b[1], b[2], c[1], c[2], d[1], d[2] })
		end
	end
end

local hillSides, hillTops, hillCrests = {}, {}, {}
for _, hill in ipairs(hills) do
	for index, ring in ipairs({ hillSides, hillTops, hillCrests }) do
		local share = 1.25 - index * 0.3
		local lift = (index - 1) * 6
		table.insert(
			ring,
			Shapes.blob(random, hill.x - lift, hill.y - lift, hill.halfWidth * share, hill.halfHeight * share, 0.18, 11)
		)
	end
end

local trees = {}
for _, wood in ipairs(woods) do
	for y = wood.y - wood.halfHeight, wood.y + wood.halfHeight, 7 do
		for x = wood.x - wood.halfWidth, wood.x + wood.halfWidth, 8 do
			local tx, ty = x + random(-3, 3), y + random(-3, 3)
			local out = ((tx - wood.x) / wood.halfWidth) ^ 2 + ((ty - wood.y) / wood.halfHeight) ^ 2
			if out < random(0.5, 1.2) and Shapes.distance(roads, tx, ty) > 6 and Shapes.distance({ river }, tx, ty) > 6 then
				table.insert(trees, { x = tx, y = ty, size = random(3.5, 5) })
			end
		end
	end
end

--- A built-up patch: its ground, and the buildings on it
local grounds, buildings, core = {}, {}, {}

---@param place { x: number, y: number, halfWidth: number, halfHeight: number }
---@param spacing number
local function builtUp(place, spacing)
	local ground = Shapes.blob(random, place.x, place.y, place.halfWidth, place.halfHeight, 0.1, 14)
	table.insert(grounds, ground)
	for y = place.y - place.halfHeight, place.y + place.halfHeight, spacing do
		for x = place.x - place.halfWidth, place.x + place.halfWidth, spacing do
			local bx, by = x + random(-1, 1), y + random(-1, 1)
			if
				Shapes.contains(ground, bx, by)
				and Shapes.distance(roads, bx, by) > 3.5
				and Shapes.distance({ river }, bx, by) > 5
			then
				table.insert(buildings, Shapes.box(bx, by, random(2.5, 4), random(2.5, 4)))
			end
		end
	end
end

builtUp(city, 5.5)
for _, town in ipairs(towns) do
	builtUp({ x = town.x, y = town.y, halfWidth = town.size * 1.3, halfHeight = town.size * 0.9 }, 6.5)
end
for _ = 1, 26 do
	local x, y = 428 + random(-20, 20), 178 + random(-13, 13)
	if Shapes.distance(roads, x, y) > 3 and Shapes.distance({ river }, x, y) > 6 then
		table.insert(core, Shapes.box(x, y, random(4, 6.5), random(4, 6.5)))
	end
end

---@type AreaMap
return {
	name = "The Region",
	width = WIDTH,
	height = HEIGHT,
	land = { Shapes.points({ 0, 0, WIDTH, 0, WIDTH, HEIGHT, 0, HEIGHT }) },
	previous = { x = 320, y = 150, width = 160, height = 80 },
	layers = {
		{ kind = "field", areas = fields[1] },
		{ kind = "cropField", areas = fields[2] },
		{ kind = "darkField", areas = fields[3] },
		{ kind = "hillSide", areas = hillSides },
		{ kind = "hillTop", areas = hillTops },
		{ kind = "hillCrest", areas = hillCrests },
		{ kind = "wood", spots = trees },
		{ kind = "stream", paths = { river } },
		{ kind = "country road", paths = lanes },
		{ kind = "urban", areas = grounds },
		{ kind = "building", areas = buildings },
		{ kind = "tower", areas = core },
		{ kind = "highway", paths = mainRoads },
		{ kind = "cityRing", paths = { ringRoad } },
	},
}
