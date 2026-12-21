---@class Point
---@field x number
---@field y number

--- Shapes made of points, joined in order and closed
---@class Polygon
local Polygon = {}

--- Whether a point is inside the shape (edges count either way)
---@param points Point[]
---@param x number
---@param y number
---@return boolean
function Polygon.contains(points, x, y)
	local inside = false
	local previous = points[#points]
	for _, point in ipairs(points) do
		-- Count the edges that cross a line running right from the point
		if (point.y > y) ~= (previous.y > y) then
			local crossingX = (previous.x - point.x) * (y - point.y) / (previous.y - point.y) + point.x
			if x < crossingX then
				inside = not inside
			end
		end
		previous = point
	end

	return inside
end

--- The smallest box that holds the shape
---@param points Point[]
---@return number left
---@return number top
---@return number right
---@return number bottom
function Polygon.bounds(points)
	local left, top, right, bottom = math.huge, math.huge, -math.huge, -math.huge
	for _, point in ipairs(points) do
		left, right = math.min(left, point.x), math.max(right, point.x)
		top, bottom = math.min(top, point.y), math.max(bottom, point.y)
	end

	return left, top, right, bottom
end

return Polygon
