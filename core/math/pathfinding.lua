local Vec2 = require("core.math.vec2")

--- Shortest paths on a square grid, moving in eight directions
local Pathfinding = {}

local STRAIGHT_COST = 1
local DIAGONAL_COST = math.sqrt(2)

local STEPS = {
	{ 1, 0 },
	{ -1, 0 },
	{ 0, 1 },
	{ 0, -1 },
	{ 1, 1 },
	{ 1, -1 },
	{ -1, 1 },
	{ -1, -1 },
}

---@class PathNode
---@field x number
---@field y number
---@field cost number Distance from the start
---@field estimate number Cost plus the least possible distance left
---@field previous PathNode?
---@field closed boolean

--- Length of the shortest path between two tiles if nothing is in the way
---@param dx number
---@param dy number
---@return number
local function distance(dx, dy)
	dx, dy = math.abs(dx), math.abs(dy)
	return STRAIGHT_COST * math.abs(dx - dy) + DIAGONAL_COST * math.min(dx, dy)
end

---@param open PathNode[]
---@return PathNode
local function takeBest(open)
	local best = 1
	for i = 2, #open do
		if open[i].estimate < open[best].estimate then
			best = i
		end
	end
	local node = open[best] --[[@as PathNode]]
	table.remove(open, best)
	return node
end

---@param node PathNode
---@return Vec2[]
local function walkBack(node)
	local path = {}
	---@type PathNode?
	local current = node
	while current and current.previous do
		table.insert(path, 1, Vec2.new(current.x, current.y))
		current = current.previous
	end
	return path
end

--- The tiles to step through from start to goal, leaving out the start. Diagonal steps never cut
--- past a blocked tile.
---@param start Vec2 Whole tile coordinates
---@param goal Vec2 Whole tile coordinates
---@param isWalkable fun(x: number, y: number): boolean Must be false outside the grid
---@return Vec2[]? path Nil if the goal cannot be reached, empty if it is the start
function Pathfinding.find(start, goal, isWalkable)
	local startX, startY = start:xy()
	local goalX, goalY = goal:xy()

	if not isWalkable(goalX, goalY) then
		return nil
	end

	---@type table<string, PathNode>
	local nodes = {}
	local first = { x = startX, y = startY, cost = 0, estimate = 0, closed = false }
	nodes[startX .. "," .. startY] = first
	local open = { first }

	while #open > 0 do
		local node = takeBest(open)
		if node.x == goalX and node.y == goalY then
			return walkBack(node)
		end
		node.closed = true

		for _, step in ipairs(STEPS) do
			local dx, dy = step[1], step[2]
			local x, y = node.x + dx, node.y + dy
			local diagonal = dx ~= 0 and dy ~= 0

			if isWalkable(x, y) and (not diagonal or (isWalkable(x, node.y) and isWalkable(node.x, y))) then
				local cost = node.cost + (diagonal and DIAGONAL_COST or STRAIGHT_COST)
				local key = x .. "," .. y
				local neighbour = nodes[key]

				if not neighbour then
					neighbour = { x = x, y = y, cost = math.huge, estimate = math.huge, closed = false }
					nodes[key] = neighbour
					table.insert(open, neighbour)
				end

				if not neighbour.closed and cost < neighbour.cost then
					neighbour.cost = cost
					neighbour.estimate = cost + distance(goalX - x, goalY - y)
					neighbour.previous = node
				end
			end
		end
	end

	return nil
end

return Pathfinding
