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
---@field order integer How many were found before it, which settles ties
---@field place integer Where it is in the heap

--- Spreads rows far enough apart that no two tiles share a key
local ROW_KEY = 2 ^ 20

--- Length of the shortest path between two tiles if nothing is in the way
---@param dx number
---@param dy number
---@return number
local function distance(dx, dy)
	dx, dy = math.abs(dx), math.abs(dy)
	return STRAIGHT_COST * math.abs(dx - dy) + DIAGONAL_COST * math.min(dx, dy)
end

---@param node PathNode
---@param other PathNode
---@return boolean
local function isBefore(node, other)
	if node.estimate ~= other.estimate then
		return node.estimate < other.estimate
	end
	return node.order < other.order
end

--- Moves a node up the heap to where it belongs, given that it is new or its estimate has fallen
---@param open PathNode[] A binary heap, the best first
---@param node PathNode
local function moveUp(open, node)
	local place = node.place
	while place > 1 do
		local above = math.floor(place / 2)
		local parent = open[above] --[[@as PathNode]]
		if not isBefore(node, parent) then
			break
		end
		open[place], parent.place = parent, place
		place = above
	end
	open[place], node.place = node, place
end

--- Takes the best node out of the heap
---@param open PathNode[] Not empty
---@return PathNode
local function takeBest(open)
	local best = open[1] --[[@as PathNode]]
	local count = #open - 1
	local node = table.remove(open) --[[@as PathNode]]
	if count == 0 then
		return best
	end

	-- The last one goes in its place, and down to where it belongs
	local place = 1
	while place * 2 <= count do
		local below = place * 2
		if below < count and isBefore(open[below + 1], open[below]) then
			below = below + 1
		end
		local child = open[below] --[[@as PathNode]]
		if not isBefore(child, node) then
			break
		end
		open[place], child.place = child, place
		place = below
	end
	open[place], node.place = node, place

	return best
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
---@param isWalkable fun(x: number, y: number): boolean Must be false outside the grid. Asked once for each tile.
---@return Vec2[]? path Nil if the goal cannot be reached, empty if it is the start
function Pathfinding.find(start, goal, isWalkable)
	local startX, startY = start:xy()
	local goalX, goalY = goal:xy()

	---@type table<number, boolean>
	local known = {}
	---@param x number
	---@param y number
	---@return boolean
	local function isOpen(x, y)
		local key = y * ROW_KEY + x
		local answer = known[key]
		if answer == nil then
			answer = isWalkable(x, y)
			known[key] = answer
		end
		return answer
	end

	if not isOpen(goalX, goalY) then
		return nil
	end

	---@type table<number, PathNode>
	local nodes = {}
	local first = { x = startX, y = startY, cost = 0, estimate = 0, closed = false, order = 1, place = 1 }
	nodes[startY * ROW_KEY + startX] = first
	local open, found = { first }, 1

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

			if isOpen(x, y) and (not diagonal or (isOpen(x, node.y) and isOpen(node.x, y))) then
				local cost = node.cost + (diagonal and DIAGONAL_COST or STRAIGHT_COST)
				local key = y * ROW_KEY + x
				local neighbour = nodes[key]

				if not neighbour then
					found = found + 1
					neighbour = { x = x, y = y, cost = math.huge, estimate = math.huge, closed = false, order = found, place = #open + 1 }
					nodes[key] = neighbour
					open[neighbour.place] = neighbour
				end

				if not neighbour.closed and cost < neighbour.cost then
					neighbour.cost = cost
					neighbour.estimate = cost + distance(goalX - x, goalY - y)
					neighbour.previous = node
					moveUp(open, neighbour)
				end
			end
		end
	end

	return nil
end

return Pathfinding
