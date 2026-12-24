local Shapes = require("game.agency.map_shapes")

--- A few streets, seen close enough to tell each house and its garden, with a park

local WIDTH, HEIGHT = 800, 400

local mainStreet = Shapes.curve({ -30, 236, 180, 250, 390, 256, 600, 246, 830, 232 })
local sideStreets = {
	Shapes.curve({ 176, -30, 170, 110, 180, 250, 196, 430 }),
	Shapes.curve({ 614, -30, 606, 120, 596, 246, 576, 430 }),
	Shapes.curve({ 172, 112, 290, 84, 420, 82, 530, 100, 606, 122 }),
	Shapes.curve({ 330, 254, 322, 300, 330, 338 }),
	Shapes.curve({ -30, 96, 70, 122, 171, 112 }),
	Shapes.curve({ 606, 122, 700, 134, 830, 104 }),
	Shapes.curve({ 592, 338, 690, 342, 760, 330, 830, 338 }),
}
local turningCircle = { x = 330, y = 340, size = 24 }
local streets = { mainStreet, unpack(sideStreets) }

local park = Shapes.curve({ 396, 284, 480, 280, 558, 284, 566, 340, 554, 424, 470, 430, 392, 420, 386, 350 }, true)
local parkPaths = {
	Shapes.curve({ 410, 262, 430, 310, 480, 336, 530, 362, 556, 410 }),
	Shapes.curve({ 388, 372, 440, 356, 480, 336, 520, 300, 576, 290 }),
}

local random = Shapes.random(1907)
local gardens, drives, roofs, ridges, sheds, trees = {}, {}, {}, {}, {}, {}

--- Room taken by each house's plot, as circles
local plots = {}
local PLOT_WIDTH, PLOT_DEPTH = 38, 54
local STREET_HALF = 13

--- Whether a plot here would be clear of the streets, the park and the other plots
---@param x number
---@param y number
---@return boolean
local function isFree(x, y)
	if Shapes.distance(streets, x, y) < STREET_HALF + PLOT_DEPTH / 2 - 4 then
		return false
	end
	if (x - turningCircle.x) ^ 2 + (y - turningCircle.y) ^ 2 < 46 ^ 2 then
		return false
	end
	if Shapes.contains(park, x, y) or Shapes.distance({ park }, x, y) < 22 then
		return false
	end
	for _, plot in ipairs(plots) do
		if (x - plot.x) ^ 2 + (y - plot.y) ^ 2 < 39 ^ 2 then
			return false
		end
	end
	return true
end

--- A house facing its street, with a drive to it and a garden behind
---@param x number The middle of the plot
---@param y number
---@param angle number Of the street
---@param backX number Away from the street
---@param backY number
local function house(x, y, angle, backX, backY)
	table.insert(plots, { x = x, y = y })
	table.insert(gardens, Shapes.box(x, y, PLOT_WIDTH, PLOT_DEPTH - 3, angle))

	local alongX, alongY = math.cos(angle), math.sin(angle)
	local side = random(0, 1) < 0.5 and -1 or 1
	local driveX, driveY = x + alongX * side * 10, y + alongY * side * 10
	table.insert(drives, Shapes.box(driveX - backX * 19, driveY - backY * 19, 9, 24, angle))

	local width, depth = random(22, 28), random(16, 20)
	local hx, hy = x - backX * 5 - alongX * side * 3, y - backY * 5 - alongY * side * 3
	table.insert(roofs, Shapes.box(hx, hy, width, depth, angle))
	-- The half of the roof that faces away, in shade
	table.insert(ridges, Shapes.box(hx + backX * depth / 4, hy + backY * depth / 4, width, depth / 2, angle))

	if random(0, 1) < 0.35 then
		local shedX = x + backX * 17 + alongX * side * 10
		local shedY = y + backY * 17 + alongY * side * 10
		table.insert(sheds, Shapes.box(shedX, shedY, 9, 8, angle))
	end
	for _ = 1, math.floor(random(0, 2.9)) do
		local across, back = random(-14, 14), random(11, 22)
		table.insert(trees, {
			x = x + alongX * across + backX * back,
			y = y + alongY * across + backY * back,
			size = random(3.5, 6),
		})
	end
end

for _, street in ipairs(streets) do
	Shapes.along(street, PLOT_WIDTH + 3, function(x, y, alongX, alongY)
		for _, side in ipairs({ -1, 1 }) do
			local backX, backY = -alongY * side, alongX * side
			local reach = STREET_HALF + PLOT_DEPTH / 2
			local px, py = x + backX * reach, y + backY * reach
			if isFree(px, py) then
				house(px, py, math.atan2(alongY, alongX), backX, backY)
			end
		end
	end)
end

-- Trees fill what no house took, thickly in the park
for y = 8, HEIGHT, 22 do
	for x = 8, WIDTH, 22 do
		local tx, ty = x + random(-8, 8), y + random(-8, 8)
		local inPark = Shapes.contains(park, tx, ty)
		local chance = inPark and 0.45 or 0.4
		local clear = Shapes.distance(streets, tx, ty) > STREET_HALF + 8
			and Shapes.distance(parkPaths, tx, ty) > 10
			and (tx - turningCircle.x) ^ 2 + (ty - turningCircle.y) ^ 2 > 34 ^ 2
		for _, plot in ipairs(plots) do
			clear = clear and (tx - plot.x) ^ 2 + (ty - plot.y) ^ 2 > 30 ^ 2
		end
		local nearPlayground = (tx - 512) ^ 2 + (ty - 324) ^ 2 < 36 ^ 2
		if clear and not nearPlayground and random(0, 1) < chance then
			table.insert(trees, { x = tx, y = ty, size = random(5, inPark and 10 or 7) })
		end
	end
end

---@type AreaMap
return {
	name = "The Neighbourhood",
	width = WIDTH,
	height = HEIGHT,
	land = { Shapes.points({ 0, 0, WIDTH, 0, WIDTH, HEIGHT, 0, HEIGHT }) },
	layers = {
		{ kind = "park", areas = { park } },
		{ kind = "footpath", paths = parkPaths },
		{ kind = "playground", areas = { Shapes.box(512, 322, 50, 34, 0.1) } },
		{
			kind = "playEquipment",
			areas = { Shapes.box(500, 316, 16, 5, 0.6), Shapes.box(522, 330, 18, 4, 0.1) },
			spots = { { x = 524, y = 314, size = 5 }, { x = 501, y = 332, size = 3 } },
		},
		{ kind = "garden", areas = gardens },
		{ kind = "drive", areas = drives },
		{ kind = "street", paths = streets, spots = { turningCircle } },
		{ kind = "centreLine", paths = { mainStreet } },
		{ kind = "house", areas = roofs },
		{ kind = "roofShade", areas = ridges },
		{ kind = "shed", areas = sheds },
		{ kind = "tree", spots = trees },
	},
}
