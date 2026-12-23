local Pathfinding = require("core.math.pathfinding")
local Vec2 = require("core.math.vec2")

---@param rows string[]
---@return fun(x: number, y: number): boolean
local function walkable(rows)
	return function(x, y)
		local column = x --[[@as integer]]
		return rows[y] ~= nil and rows[y]:sub(column, column) == "."
	end
end

describe("Pathfinding", function()
	it("finds the way to the tile that is the least walk away, counting what is added", function()
		local rows = { "......." }
		---@param x number
		---@return number?
		local function extraFor(x)
			return (x == 1 and 0) or (x == 6 and 0) or nil
		end

		local path, goal = Pathfinding.findNearest(Vec2.new(3, 1), walkable(rows), extraFor)
		assert.are.same({ Vec2.new(2, 1), Vec2.new(1, 1) }, path)
		assert.are.same(Vec2.new(1, 1), goal)

		local _, further = Pathfinding.findNearest(Vec2.new(3, 1), walkable(rows), function(x)
			return (x == 1 and 5) or (x == 6 and 0) or nil
		end)
		assert.are.same(Vec2.new(6, 1), further)
	end)

	it("finds nothing when no tile that can be reached will do", function()
		local path = Pathfinding.findNearest(Vec2.new(1, 1), walkable({ ".#." }), function(x)
			return x == 3 and 0 or nil
		end)

		assert.is_nil(path)
	end)

	it("steps diagonally across open floor, leaving out the start", function()
		local path = Pathfinding.find(Vec2.new(1, 1), Vec2.new(3, 3), walkable({ "...", "...", "..." }))

		assert.are.same({ Vec2.new(2, 2), Vec2.new(3, 3) }, path)
	end)

	it("goes around a wall without cutting its corner", function()
		local path = Pathfinding.find(Vec2.new(1, 1), Vec2.new(3, 1), walkable({ ".#.", ".#.", "..." }))

		assert.are.same({
			Vec2.new(1, 2),
			Vec2.new(1, 3),
			Vec2.new(2, 3),
			Vec2.new(3, 3),
			Vec2.new(3, 2),
			Vec2.new(3, 1),
		}, path)
	end)

	it("finds nothing when the goal is walled off or blocked", function()
		local isWalkable = walkable({ ".#.", ".#." })

		assert.is_nil(Pathfinding.find(Vec2.new(1, 1), Vec2.new(3, 1), isWalkable))
		assert.is_nil(Pathfinding.find(Vec2.new(1, 1), Vec2.new(2, 1), isWalkable))
	end)

	it("asks about each tile no more than once", function()
		local isWalkable = walkable({ ".....", ".###.", "....." })
		local asked = {}
		Pathfinding.find(Vec2.new(1, 1), Vec2.new(5, 3), function(x, y)
			local key = x .. "," .. y
			assert.is_nil(asked[key])
			asked[key] = true
			return isWalkable(x, y)
		end)
	end)

	it("returns an empty path when already there", function()
		assert.are.same({}, Pathfinding.find(Vec2.new(1, 1), Vec2.new(1, 1), walkable({ "." })))
	end)
end)
