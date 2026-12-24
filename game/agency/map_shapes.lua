local Random = require("core.random")
local Polygon = require("core.math.polygon")

--- The geometry the maps are made with. Shapes and lines are flat lists of numbers, x then y. What
--- is random comes from a seed, so that a map is the same every time. It draws nothing.
---@class MapShapes
local MapShapes = {}

--- The finest the random numbers are cut
local STEPS = 10000
--- How many straight pieces a curve is cut into between each two of its points
local CURVE_STEPS = 8

--- A stream of random numbers between two bounds
---@param seed integer
---@return fun(low: number, high: number): number
function MapShapes.random(seed)
	local random = Random.new(seed)
	-- A small seed's first numbers are all near the bottom of their range
	for _ = 1, 3 do
		random:integer(0, 1)
	end
	return function(low, high)
		return low + (high - low) * random:integer(0, STEPS) / STEPS
	end
end

--- A smooth curve through points (Catmull and Rom's)
---@param points number[]
---@param closed boolean? Whether it comes back round to the start
---@return number[]
function MapShapes.curve(points, closed)
	local count = #points / 2
	---@param index integer
	---@return number x
	---@return number y
	local function at(index)
		local held = closed and (index - 1) % count + 1 or math.max(1, math.min(count, index))
		return points[held * 2 - 1], points[held * 2]
	end

	local curve = {}
	for index = 1, closed and count or count - 1 do
		local ax, ay = at(index - 1)
		local bx, by = at(index)
		local cx, cy = at(index + 1)
		local dx, dy = at(index + 2)
		for step = 0, CURVE_STEPS - 1 do
			local t = step / CURVE_STEPS
			---@param a number
			---@param b number
			---@param c number
			---@param d number
			---@return number
			local function mix(a, b, c, d)
				return 0.5
					* (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
			end
			table.insert(curve, mix(ax, bx, cx, dx))
			table.insert(curve, mix(ay, by, cy, dy))
		end
	end
	if not closed then
		table.insert(curve, points[#points - 1])
		table.insert(curve, points[#points])
	end

	return curve
end

--- A rectangle by its centre, turned by an angle
---@param x number
---@param y number
---@param width number
---@param height number
---@param angle number?
---@return number[]
function MapShapes.box(x, y, width, height, angle)
	local cos, sin = math.cos(angle or 0), math.sin(angle or 0)
	local corners = {}
	for _, corner in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
		local dx, dy = corner[1] * width / 2, corner[2] * height / 2
		table.insert(corners, x + dx * cos - dy * sin)
		table.insert(corners, y + dx * sin + dy * cos)
	end
	return corners
end

--- A rough round shape
---@param random fun(low: number, high: number): number
---@param x number
---@param y number
---@param radiusX number
---@param radiusY number
---@param wobble number How far in or out an edge may be, as a share of the radius
---@param corners integer
---@return number[]
function MapShapes.blob(random, x, y, radiusX, radiusY, wobble, corners)
	local points = {}
	for index = 0, corners - 1 do
		local angle = index / corners * math.pi * 2
		local reach = 1 + random(-wobble, wobble)
		table.insert(points, x + math.cos(angle) * radiusX * reach)
		table.insert(points, y + math.sin(angle) * radiusY * reach)
	end
	return MapShapes.curve(points, true)
end

--- A shape's edges broken up, as a coast is, by moving the middle of each one aside, again and again
---@param random fun(low: number, high: number): number
---@param points number[]
---@param share number The furthest a middle moves, as a share of its edge
---@param times integer
---@return number[]
function MapShapes.roughen(random, points, share, times)
	for _ = 1, times do
		local rough = {}
		for index = 1, #points, 2 do
			local ax, ay = points[index], points[index + 1]
			local bx, by = points[index + 2] or points[1], points[index + 3] or points[2]
			local aside = random(-share, share)
			table.insert(rough, ax)
			table.insert(rough, ay)
			table.insert(rough, (ax + bx) / 2 - (by - ay) * aside)
			table.insert(rough, (ay + by) / 2 + (bx - ax) * aside)
		end
		points = rough
	end
	return points
end

--- Calls `visit` at even steps along a line, with the way the line is heading there
---@param path number[]
---@param spacing number
---@param visit fun(x: number, y: number, alongX: number, alongY: number)
function MapShapes.along(path, spacing, visit)
	local next = spacing / 2
	for index = 1, #path - 3, 2 do
		local ax, ay, bx, by = path[index], path[index + 1], path[index + 2], path[index + 3]
		local length = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
		while next <= length do
			local share = next / length
			visit(ax + (bx - ax) * share, ay + (by - ay) * share, (bx - ax) / length, (by - ay) / length)
			next = next + spacing
		end
		next = next - length
	end
end

--- How far a point is from the nearest of some lines
---@param paths number[][]
---@param x number
---@param y number
---@return number
function MapShapes.distance(paths, x, y)
	local best = math.huge
	for _, path in ipairs(paths) do
		for index = 1, #path - 3, 2 do
			local ax, ay = path[index], path[index + 1]
			local dx, dy = path[index + 2] - ax, path[index + 3] - ay
			local length = dx * dx + dy * dy
			local share = length > 0 and math.max(0, math.min(1, ((x - ax) * dx + (y - ay) * dy) / length)) or 0
			best = math.min(best, (x - ax - dx * share) ^ 2 + (y - ay - dy * share) ^ 2)
		end
	end
	return math.sqrt(best)
end

--- The parts of lines that are in the places to be kept
---@param paths number[][]
---@param keep fun(x: number, y: number): boolean
---@return number[][]
function MapShapes.clip(paths, keep)
	local parts = {}
	for _, path in ipairs(paths) do
		local part = {}
		local function finish()
			if #part >= 4 then
				table.insert(parts, part)
			end
			part = {}
		end
		MapShapes.along(path, 4, function(x, y)
			if keep(x, y) then
				table.insert(part, x)
				table.insert(part, y)
			else
				finish()
			end
		end)
		finish()
	end
	return parts
end

--- A line moved sideways: to its left, looking along it on screen, for a distance above 0
---@param path number[]
---@param distance number
---@return number[]
function MapShapes.beside(path, distance)
	local moved = {}
	for index = 1, #path - 1, 2 do
		local before = index > 1 and index - 2 or index
		local after = index < #path - 1 and index + 2 or index
		local dx, dy = path[after] - path[before], path[after + 1] - path[before + 1]
		local length = math.sqrt(dx * dx + dy * dy)
		table.insert(moved, path[index] + dy / length * distance)
		table.insert(moved, path[index + 1] - dx / length * distance)
	end
	return moved
end

---@param flat number[]
---@return Point[]
function MapShapes.points(flat)
	local points = {}
	for index = 1, #flat, 2 do
		table.insert(points, { x = flat[index], y = flat[index + 1] })
	end
	return points
end

--- Whether a point is inside a flat shape
---@param flat number[]
---@param x number
---@param y number
---@return boolean
function MapShapes.contains(flat, x, y)
	return Polygon.contains(MapShapes.points(flat), x, y)
end

return MapShapes
