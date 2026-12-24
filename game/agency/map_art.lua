local MapShapes = require("game.agency.map_shapes")

--- Draws a map's land and layers, in the map's own units. The colours are all muted and none near
--- yellow, orange or red, so that the calls' dots stand out.
---@class MapArt
local MapArt = {}

--- What a kind of layer looks like
---@class MapStyle
---@field fill Colour? Of its areas and spots
---@field line Colour? Of its paths
---@field width number? Of its paths
---@field edge Colour? Round its paths, drawn under all of them so that junctions join up
---@field edgeWidth number?
---@field outline Colour? Round its areas
---@field dash number? The length of its paths' dashes, and of the gaps
---@field sleepers number? How far apart the sleepers across its paths are
---@field mark fun(spot: { x: number, y: number, size: number }, style: MapStyle)? Draws a spot

local WATER = { 0.08, 0.15, 0.26 }
local SHALLOWS = { 0.12, 0.23, 0.36 }
local SHORE = { 0.36, 0.5, 0.58 }
local LAND = { 0.19, 0.26, 0.2 }
local URBAN = { 0.2, 0.22, 0.25 }
local ROAD_EDGE = { 0.08, 0.09, 0.11 }
local SHALLOWS_WIDTH = 22
local SHORE_WIDTH = 1.5

--- A tree seen from above, with its shadow
---@param spot { x: number, y: number, size: number }
---@param style MapStyle
local function tree(spot, style)
	love.graphics.setColor(0, 0, 0, 0.25)
	love.graphics.circle("fill", spot.x + spot.size * 0.35, spot.y + spot.size * 0.35, spot.size)
	love.graphics.setColor(style.fill)
	love.graphics.circle("fill", spot.x, spot.y, spot.size)
	love.graphics.setColor(1, 1, 1, 0.07)
	love.graphics.circle("fill", spot.x - spot.size * 0.25, spot.y - spot.size * 0.25, spot.size * 0.55)
end

--- A mountain, lit from the left
---@param spot { x: number, y: number, size: number }
local function peak(spot)
	local x, y, size = spot.x, spot.y, spot.size
	local top = y - size * 0.8
	love.graphics.setColor(0.53, 0.56, 0.58)
	love.graphics.polygon("fill", x - size, y + size * 0.5, x, top, x, y + size * 0.5)
	love.graphics.setColor(0.31, 0.33, 0.37)
	love.graphics.polygon("fill", x, top, x + size, y + size * 0.5, x, y + size * 0.5)
	love.graphics.setColor(0.8, 0.83, 0.87)
	love.graphics.polygon("fill", x - size * 0.35, top + size * 0.45, x, top, x + size * 0.35, top + size * 0.45)
end

--- A town's mark: a square, so as not to look like a call
---@param spot { x: number, y: number, size: number }
---@param style MapStyle
local function square(spot, style)
	local half = spot.size / 2
	love.graphics.setColor(ROAD_EDGE)
	love.graphics.rectangle("fill", spot.x - half - 1.5, spot.y - half - 1.5, spot.size + 3, spot.size + 3)
	love.graphics.setColor(style.fill)
	love.graphics.rectangle("fill", spot.x - half, spot.y - half, spot.size, spot.size)
end

--- A city's mark: a square with its middle cut out
---@param spot { x: number, y: number, size: number }
---@param style MapStyle
local function hollowSquare(spot, style)
	square(spot, style)
	love.graphics.setColor(ROAD_EDGE)
	local hole = spot.size * 0.36
	love.graphics.rectangle("fill", spot.x - hole / 2, spot.y - hole / 2, hole, hole)
end

---@param spot { x: number, y: number, size: number }
---@param style MapStyle
local function disc(spot, style)
	love.graphics.setColor(style.fill)
	love.graphics.circle("fill", spot.x, spot.y, spot.size)
end

---@type table<string, MapStyle>
local STYLES = {
	park = { fill = { 0.19, 0.34, 0.22 } },
	footpath = { line = { 0.42, 0.45, 0.39 }, width = 4 },
	playground = { fill = { 0.45, 0.42, 0.36 }, outline = { 0.62, 0.62, 0.58 } },
	playEquipment = { fill = { 0.72, 0.75, 0.8 }, mark = disc },
	garden = { fill = { 0.22, 0.33, 0.22 }, outline = { 0.36, 0.44, 0.32 } },
	drive = { fill = { 0.36, 0.37, 0.38 } },
	street = {
		fill = { 0.3, 0.32, 0.36 },
		line = { 0.3, 0.32, 0.36 },
		width = 20,
		edge = { 0.5, 0.52, 0.53 },
		edgeWidth = 28,
		mark = disc,
	},
	centreLine = { line = { 0.6, 0.62, 0.65 }, width = 1.5, dash = 9 },
	house = { fill = { 0.6, 0.6, 0.66 } },
	roofShade = { fill = { 0.45, 0.46, 0.53 } },
	shed = { fill = { 0.39, 0.4, 0.44 } },
	tree = { fill = { 0.14, 0.4, 0.25 }, mark = tree },

	urban = { fill = URBAN },
	lane = { line = { 0.37, 0.39, 0.43 }, width = 4 },
	building = { fill = { 0.46, 0.48, 0.54 } },
	paleBuilding = { fill = { 0.57, 0.58, 0.63 } },
	publicBuilding = { fill = { 0.66, 0.69, 0.76 }, outline = ROAD_EDGE },
	playingField = { fill = { 0.22, 0.4, 0.26 }, outline = { 0.6, 0.68, 0.6 } },
	track = { line = { 0.6, 0.68, 0.6 }, width = 2 },
	square = { fill = { 0.52, 0.52, 0.5 } },
	fountain = { fill = { 0.25, 0.45, 0.62 }, mark = disc },
	road = { line = { 0.68, 0.7, 0.72 }, width = 10, edge = ROAD_EDGE, edgeWidth = 14 },
	railway = { line = { 0.66, 0.67, 0.72 }, width = 2, edge = ROAD_EDGE, edgeWidth = 8, sleepers = 7 },

	alley = { line = { 0.33, 0.35, 0.4 }, width = 1.5 },
	shadow = { fill = { 0.06, 0.07, 0.09 } },
	tower = { fill = { 0.66, 0.7, 0.78 }, outline = { 0.8, 0.83, 0.89 } },
	midTower = { fill = { 0.53, 0.57, 0.66 }, outline = { 0.65, 0.69, 0.77 } },
	downtown = { fill = { 0.27, 0.3, 0.36 } },
	avenue = { line = { 0.6, 0.62, 0.66 }, width = 5, edge = ROAD_EDGE, edgeWidth = 9 },
	ringRoad = { line = { 0.68, 0.7, 0.73 }, width = 6, edge = ROAD_EDGE, edgeWidth = 10 },

	field = { fill = { 0.23, 0.31, 0.21 }, outline = { 0.3, 0.37, 0.26 } },
	cropField = { fill = { 0.3, 0.32, 0.22 }, outline = { 0.3, 0.37, 0.26 } },
	darkField = { fill = { 0.16, 0.24, 0.18 }, outline = { 0.3, 0.37, 0.26 } },
	hillSide = { fill = { 0.27, 0.33, 0.25 }, outline = { 0.4, 0.46, 0.35 } },
	hillTop = { fill = { 0.32, 0.37, 0.28 }, outline = { 0.46, 0.51, 0.39 } },
	hillCrest = { fill = { 0.37, 0.41, 0.31 }, outline = { 0.53, 0.57, 0.45 } },
	wood = { fill = { 0.11, 0.3, 0.2 }, mark = tree },
	stream = { line = { 0.22, 0.42, 0.62 }, width = 5 },
	["country road"] = { line = { 0.53, 0.55, 0.53 }, width = 2 },
	highway = { line = { 0.72, 0.73, 0.73 }, width = 3, edge = ROAD_EDGE, edgeWidth = 6 },
	cityRing = { line = { 0.75, 0.77, 0.78 }, width = 2.5, edge = ROAD_EDGE, edgeWidth = 5 },

	islet = { fill = LAND, outline = SHORE },
	highGround = { fill = { 0.25, 0.3, 0.26 }, mark = disc },
	peak = { mark = peak },
	town = { fill = { 0.78, 0.8, 0.83 }, mark = square },
	cityMark = { fill = { 0.86, 0.87, 0.9 }, mark = hollowSquare },
	capital = { fill = { 0.96, 0.97, 1 }, mark = hollowSquare },
}

---@param shape number[]
local function fill(shape)
	if love.math.isConvex(shape) then
		love.graphics.polygon("fill", shape)
		return
	end
	for _, triangle in ipairs(love.math.triangulate(shape)) do
		love.graphics.polygon("fill", triangle)
	end
end

--- Lines with round ends
---@param paths number[][]
---@param width number
local function stroke(paths, width)
	love.graphics.setLineWidth(width)
	for _, path in ipairs(paths) do
		love.graphics.line(path)
		love.graphics.circle("fill", path[1], path[2], width / 2)
		love.graphics.circle("fill", path[#path - 1], path[#path], width / 2)
	end
end

--- Lines, with any spots that are part of them, as a turning circle is of its street
---@param paths number[][]
---@param spots { x: number, y: number, size: number }[]
---@param style MapStyle
local function drawPaths(paths, spots, style)
	if style.edge then
		love.graphics.setColor(style.edge)
		stroke(paths, style.edgeWidth)
		for _, spot in ipairs(spots) do
			love.graphics.circle("fill", spot.x, spot.y, spot.size + (style.edgeWidth - style.width) / 2)
		end
	end
	for _, spot in ipairs(spots) do
		style.mark(spot, style)
	end
	love.graphics.setColor(style.line)
	if style.dash then
		love.graphics.setLineWidth(style.width)
		for _, path in ipairs(paths) do
			MapShapes.along(path, style.dash * 2, function(x, y, alongX, alongY)
				local half = style.dash / 2
				love.graphics.line(x - alongX * half, y - alongY * half, x + alongX * half, y + alongY * half)
			end)
		end
		return
	end
	stroke(paths, style.width)
	if style.sleepers then
		love.graphics.setLineWidth(style.width)
		local half = style.edgeWidth / 2
		for _, path in ipairs(paths) do
			MapShapes.along(path, style.sleepers, function(x, y, alongX, alongY)
				love.graphics.line(x - alongY * half, y + alongX * half, x + alongY * half, y - alongX * half)
			end)
		end
	end
end

---@param points Point[]
---@return number[]
local function flatten(points)
	local flat = {}
	for _, point in ipairs(points) do
		table.insert(flat, point.x)
		table.insert(flat, point.y)
	end
	return flat
end

---@param area AreaMap
function MapArt.draw(area)
	love.graphics.setLineStyle("smooth")
	love.graphics.setLineJoin("none")
	love.graphics.setColor(WATER)
	love.graphics.rectangle("fill", 0, 0, area.width, area.height)

	local land = {}
	for index, points in ipairs(area.land) do
		land[index] = flatten(points)
	end

	-- A band of paler water round every shore, and the shore itself
	love.graphics.setLineJoin("bevel")
	for _, pass in ipairs({ { SHALLOWS, SHALLOWS_WIDTH }, { SHORE, SHORE_WIDTH * 2 } }) do
		love.graphics.setColor(pass[1])
		love.graphics.setLineWidth(pass[2])
		for _, shape in ipairs(land) do
			love.graphics.polygon("line", shape)
		end
	end
	love.graphics.setColor(LAND)
	for _, shape in ipairs(land) do
		fill(shape)
	end

	for _, layer in ipairs(area.layers) do
		local style = STYLES[layer.kind]
		local areas = layer.areas
		if layer.land then
			areas = land
		end
		if style then
			for _, shape in ipairs(areas or {}) do
				love.graphics.setColor(style.fill)
				fill(shape)
				if style.outline then
					love.graphics.setColor(style.outline)
					love.graphics.setLineWidth(1)
					love.graphics.polygon("line", shape)
				end
			end
			if layer.paths then
				love.graphics.setLineJoin("none")
				drawPaths(layer.paths, layer.spots or {}, style)
			else
				for _, spot in ipairs(layer.spots or {}) do
					style.mark(spot, style)
				end
			end
		end
	end
end

return MapArt
