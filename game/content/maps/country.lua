local Shapes = require("game.agency.map_shapes")

--- A whole coastline in the sea, towns as marks by size, mountains and main roads. The region is
--- in the middle, round the capital.

local WIDTH, HEIGHT = 800, 400

local random = Shapes.random(3077)

local coast = Shapes.roughen(random, {
	66,
	116,
	122,
	54,
	206,
	66,
	270,
	26,
	356,
	52,
	452,
	40,
	540,
	20,
	602,
	58,
	694,
	38,
	752,
	92,
	730,
	158,
	672,
	188,
	712,
	236,
	766,
	300,
	696,
	368,
	604,
	346,
	516,
	380,
	428,
	350,
	344,
	372,
	258,
	344,
	178,
	384,
	112,
	336,
	38,
	326,
	62,
	262,
	132,
	214,
	52,
	176,
}, 0.2, 4)

local islets = {
	Shapes.blob(random, 40, 66, 17, 11, 0.3, 9),
	Shapes.blob(random, 66, 42, 7, 5, 0.3, 7),
	Shapes.blob(random, 762, 196, 13, 19, 0.3, 9),
	Shapes.blob(random, 772, 232, 6, 6, 0.3, 7),
	Shapes.blob(random, 556, 392, 20, 7, 0.3, 9),
}

--- The region's river, which reaches the sea at both ends
local river = Shapes.curve({ 34, 296, 120, 290, 208, 254, 268, 242, 320, 232, 384, 212, 408, 208, 420, 200, 450, 186 })
local riverOn = Shapes.curve({ 450, 186, 500, 140, 556, 122, 590, 80, 602, 48 })
local tributary = Shapes.curve({ 556, 122, 610, 140, 650, 122, 690, 100 })

local capital = { x = 402, y = 208 }
local cities = { { x = 180, y = 124 }, { x = 618, y = 108 }, { x = 640, y = 310 }, { x = 196, y = 318 } }
local towns = {
	-- The region's
	{ x = 342, y = 188 },
	{ x = 372, y = 182 },
	{ x = 455, y = 198 },
	{ x = 449, y = 232 },
	{ x = 414, y = 239 },
	{ x = 358, y = 235 },
	-- And the rest
	{ x = 110, y = 100 },
	{ x = 296, y = 62 },
	{ x = 470, y = 74 },
	{ x = 716, y = 82 },
	{ x = 556, y = 222 },
	{ x = 514, y = 334 },
	{ x = 300, y = 318 },
	{ x = 90, y = 312 },
	{ x = 700, y = 344 },
}

local roads = {
	Shapes.curve({ 180, 124, 270, 160, 342, 188, 402, 208 }),
	Shapes.curve({ 618, 108, 540, 164, 455, 198, 402, 208 }),
	Shapes.curve({ 640, 310, 540, 252, 449, 232, 402, 208 }),
	Shapes.curve({ 196, 318, 290, 276, 358, 235, 402, 208 }),
	Shapes.curve({ 110, 100, 180, 124, 296, 62, 470, 74, 618, 108, 716, 82 }),
	Shapes.curve({ 90, 312, 196, 318, 300, 318, 414, 300, 514, 334, 640, 310, 700, 344 }),
	Shapes.curve({ 618, 108, 610, 170, 556, 222, 606, 268, 640, 310 }),
}

--- Ranges of mountains, each a band the peaks are scattered in
local ranges = {
	{ path = { 196, 196, 250, 110, 340, 104, 420, 124 }, width = 30, count = 34 },
	{ path = { 640, 196, 668, 244, 716, 296 }, width = 26, count = 16 },
	{ path = { 222, 344, 258, 306 }, width = 14, count = 5 },
}
local places = { capital, unpack(cities) }
for _, town in ipairs(towns) do
	table.insert(places, town)
end

--- Whether nothing that is marked is close to a point
---@param x number
---@param y number
---@param margin number
---@return boolean
local function isOpen(x, y, margin)
	if Shapes.distance(roads, x, y) < margin or Shapes.distance({ river, riverOn, tributary }, x, y) < margin then
		return false
	end
	for _, place in ipairs(places) do
		if (x - place.x) ^ 2 + (y - place.y) ^ 2 < (margin + 8) ^ 2 then
			return false
		end
	end
	return Shapes.contains(coast, x, y)
end

local peaks, highGround = {}, {}
for _, range in ipairs(ranges) do
	local path = Shapes.curve(range.path)
	Shapes.along(path, 13, function(x, y)
		local size = range.width * random(0.6, 1.2)
		table.insert(highGround, { x = x + random(-8, 8), y = y + random(-8, 8), size = size })
	end)
	local found = 0
	for _ = 1, range.count * 30 do
		if found == range.count then
			break
		end
		local start = math.floor(random(0, #path / 2 - 1.001))
		local x = path[start * 2 + 1] + random(-range.width, range.width)
		local y = path[start * 2 + 2] + random(-range.width, range.width)
		local size = random(7, 13)
		local clear = isOpen(x, y, 8)
		for _, peak in ipairs(peaks) do
			clear = clear and (x - peak.x) ^ 2 + (y - peak.y) ^ 2 > 11 ^ 2
		end
		if clear then
			found = found + 1
			table.insert(peaks, { x = x, y = y, size = size })
		end
	end
end
-- The nearer a peak is to the bottom, the later it is drawn, so that it stands in front
table.sort(peaks, function(a, b)
	return a.y < b.y
end)

local forests = {}
for _, forest in ipairs({
	{ x = 140, y = 160 },
	{ x = 400, y = 74 },
	{ x = 500, y = 290 },
	{ x = 250, y = 224 },
	{ x = 680, y = 134 },
	{ x = 380, y = 330 },
	{ x = 514, y = 190 },
}) do
	for _ = 1, 60 do
		local x, y = forest.x + random(-30, 30), forest.y + random(-18, 18)
		if isOpen(x, y, 6) then
			table.insert(forests, { x = x, y = y, size = random(2, 3.2) })
		end
	end
end

local townMarks, cityMarks = {}, {}
for _, town in ipairs(towns) do
	table.insert(townMarks, { x = town.x, y = town.y, size = 6 })
end
for _, place in ipairs(cities) do
	table.insert(cityMarks, { x = place.x, y = place.y, size = 11 })
end

---@type AreaMap
return {
	name = "The Country",
	width = WIDTH,
	height = HEIGHT,
	land = { Shapes.points(coast) },
	previous = { x = 320, y = 170, width = 160, height = 80 },
	layers = {
		{ kind = "islet", areas = islets },
		{ kind = "highGround", spots = highGround },
		{ kind = "wood", spots = forests },
		{ kind = "stream", paths = { river, riverOn, tributary } },
		{ kind = "highway", paths = roads },
		{ kind = "peak", spots = peaks },
		{ kind = "town", spots = townMarks },
		{ kind = "cityMark", spots = cityMarks },
		{ kind = "capital", spots = { { x = capital.x, y = capital.y, size = 16 } } },
	},
}
