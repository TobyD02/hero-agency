local Shapes = require("game.agency.map_shapes")
local Polygon = require("core.math.polygon")

--- A dense mesh of streets, a centre of big buildings, a river with bridges, parks and a ring road.
--- The district is left of the middle, north of the river.

local WIDTH, HEIGHT = 800, 400
local RIVER_HALF = 15

local river = Shapes.curve({
	-40,
	356,
	100,
	326,
	220,
	290,
	350,
	288,
	460,
	300,
	540,
	268,
	590,
	200,
	650,
	140,
	720,
	74,
	840,
	34,
})
local northBank = Shapes.beside(river, RIVER_HALF)
local southBank = Shapes.beside(river, -RIVER_HALF)

---@param bank number[]
---@param edge number The height of the map's edge on that side, a little beyond it
---@return Point[]
local function shore(bank, edge)
	local shape = { unpack(bank) }
	for _, corner in ipairs({ { WIDTH + 40, edge }, { -40, edge } }) do
		table.insert(shape, corner[1])
		table.insert(shape, corner[2])
	end
	return Shapes.points(shape)
end

local random = Shapes.random(880)

local ringRoad = Shapes.blob(random, 396, 196, 318, 166, 0.04, 14)
table.insert(ringRoad, ringRoad[1])
table.insert(ringRoad, ringRoad[2])
--- The avenues cross the river, as the ring road does
local avenues = {
	Shapes.curve({ -20, 190, 140, 206, 300, 202, 400, 204, 520, 196, 640, 214, 820, 260 }),
	Shapes.curve({ 250, -20, 342, 90, 420, 170, 500, 260, 560, 420 }),
	Shapes.curve({ 640, -20, 580, 70, 520, 150, 420, 250, 318, 330, 290, 420 }),
	Shapes.curve({ 60, -20, 130, 100, 170, 200, 130, 300, 90, 420 }),
}
local railway = Shapes.curve({ -20, 262, 150, 248, 320, 236, 480, 224, 600, 214, 700, 190, 820, 172 })

local parks = {
	Shapes.curve({ 196, 40, 262, 34, 290, 82, 240, 112, 190, 90 }, true),
	Shapes.curve({ 590, 290, 660, 270, 706, 306, 676, 352, 600, 344 }, true),
	Shapes.curve({ 80, 232, 124, 220, 142, 244, 100, 262 }, true),
	Shapes.curve({ 370, 330, 450, 328, 470, 366, 410, 390, 360, 366 }, true),
}
--- Where the big buildings are
local CENTRE_X, CENTRE_Y, CENTRE_RADIUS = 522, 140, 86

--- The mesh, turned differently on each side of the river
---@param spacing number
---@param angle number
---@return number[][]
local function mesh(spacing, angle)
	local lines = {}
	for _, turn in ipairs({ angle, angle + math.pi / 2 }) do
		local cos, sin = math.cos(turn), math.sin(turn)
		for offset = -480, 480, spacing do
			local aside = offset + random(-3, 3)
			local x, y = WIDTH / 2 - sin * aside, HEIGHT / 2 + cos * aside
			table.insert(lines, { x - cos * 560, y - sin * 560, x + cos * 560, y + sin * 560 })
		end
	end
	return lines
end

--- The parts of lines on one side of the river, short of the water
---@param lines number[][]
---@param bank number[]
---@param edge number
---@return number[][]
local function onSide(lines, bank, edge)
	local land = shore(bank, edge)
	return Shapes.clip(lines, function(x, y)
		return x > -8
			and x < WIDTH + 8
			and y > -8
			and y < HEIGHT + 8
			and Polygon.contains(land, x, y)
			and Shapes.distance({ river }, x, y) > RIVER_HALF + 4
	end)
end

local streets = onSide(mesh(21, 0.12), northBank, -40)
for _, street in ipairs(onSide(mesh(22, -0.5), southBank, HEIGHT + 40)) do
	table.insert(streets, street)
end

local buildings, towers, midTowers, towerShadows, trees = {}, {}, {}, {}, {}
local roads = { ringRoad, railway, unpack(avenues) }

---@param x number
---@param y number
---@param margin number
---@return boolean
local function isFree(x, y, margin)
	if Shapes.distance({ river }, x, y) < RIVER_HALF + margin + 1 or Shapes.distance(roads, x, y) < margin + 4 then
		return false
	end
	for _, park in ipairs(parks) do
		if Shapes.contains(park, x, y) or Shapes.distance({ park }, x, y) < margin then
			return false
		end
	end
	return true
end

for y = 5, HEIGHT, 7 do
	for x = 5, WIDTH, 7.5 do
		local bx, by = x + random(-1.5, 1.5), y + random(-1.5, 1.5)
		local fromCentre = math.sqrt((bx - CENTRE_X) ^ 2 + (by - CENTRE_Y) ^ 2)
		-- It thins out beyond the ring road
		local beyondRing = ((bx - 396) / 318) ^ 2 + ((by - 196) / 166) ^ 2 > 1
		local chance = beyondRing and 0.35 or 0.75
		if fromCentre > CENTRE_RADIUS and isFree(bx, by, 3) and random(0, 1) < chance then
			table.insert(buildings, Shapes.box(bx, by, random(4, 6.5), random(3.5, 5.5), random(-0.2, 0.2)))
		end
	end
end
for y = CENTRE_Y - CENTRE_RADIUS, CENTRE_Y + CENTRE_RADIUS, 13.5 do
	for x = CENTRE_X - CENTRE_RADIUS, CENTRE_X + CENTRE_RADIUS, 14 do
		local bx, by = x + random(-2, 2), y + random(-2, 2)
		local fromCentre = math.sqrt((bx - CENTRE_X) ^ 2 + (by - CENTRE_Y) ^ 2)
		if fromCentre <= CENTRE_RADIUS and isFree(bx, by, 5) then
			-- The tallest are nearest the middle, and broadest and lightest
			local height = 1 - fromCentre / CENTRE_RADIUS
			local width, depth = random(8, 11) + height * 4, random(7, 10) + height * 3
			local shadow = 2 + 6 * height
			table.insert(towerShadows, Shapes.box(bx + shadow, by + shadow, width, depth, 0.12))
			table.insert(height + random(-0.2, 0.2) > 0.42 and towers or midTowers, Shapes.box(bx, by, width, depth, 0.12))
		end
	end
end
for _, park in ipairs(parks) do
	for y = 20, HEIGHT, 9 do
		for x = 20, WIDTH, 10 do
			local tx, ty = x + random(-3, 3), y + random(-3, 3)
			if Shapes.contains(park, tx, ty) and Shapes.distance({ park }, tx, ty) > 4 and random(0, 1) < 0.6 then
				table.insert(trees, { x = tx, y = ty, size = random(2.5, 4) })
			end
		end
	end
end

---@type AreaMap
return {
	name = "The City",
	width = WIDTH,
	height = HEIGHT,
	land = { shore(northBank, -40), shore(southBank, HEIGHT + 40) },
	previous = { x = 280, y = 150, width = 200, height = 100 },
	layers = {
		{ kind = "urban", land = true },
		{ kind = "park", areas = parks },
		{ kind = "downtown", areas = { Shapes.blob(random, CENTRE_X - 4, CENTRE_Y - 4, 82, 70, 0.1, 14) } },
		{ kind = "alley", paths = streets },
		{ kind = "building", areas = buildings },
		{ kind = "shadow", areas = towerShadows },
		{ kind = "midTower", areas = midTowers },
		{ kind = "tower", areas = towers },
		{ kind = "avenue", paths = avenues },
		{ kind = "ringRoad", paths = { ringRoad } },
		{ kind = "railway", paths = { railway } },
		{ kind = "tree", spots = trees },
	},
}
