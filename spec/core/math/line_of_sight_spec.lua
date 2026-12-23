local LineOfSight = require("core.math.line_of_sight")

---@param rows string[] "#" is closed, anything else open
---@return fun(x: integer, y: integer): boolean
local function grid(rows)
	return function(x, y)
		local row = rows[y]
		return row ~= nil and x >= 1 and x <= #row and row:sub(x, x) ~= "#"
	end
end

describe("LineOfSight", function()
	it("is clear across open floor", function()
		assert.is_true(LineOfSight.isClear(1, 1, 5, 3, grid({ ".....", ".....", "....." })))
	end)

	it("is stopped by a wall in the way", function()
		assert.is_false(LineOfSight.isClear(1, 1, 3, 1, grid({ ".#." })))
	end)

	it("passes one corner diagonally, but not between two", function()
		assert.is_true(LineOfSight.isClear(1, 1, 2, 2, grid({ ".#", ".." })))
		assert.is_false(LineOfSight.isClear(1, 1, 2, 2, grid({ ".#", "#." })))
	end)

	it("is the same both ways between any two tiles", function()
		local rows = { "......", ".#..#.", "...#..", "#.....", "..##..", "......" }
		local isOpen = grid(rows)
		for one = 0, 35 do
			for two = 0, 35 do
				local x, y, otherX, otherY = one % 6 + 1, math.floor(one / 6) + 1, two % 6 + 1, math.floor(two / 6) + 1
				local there = LineOfSight.isClear(x, y, otherX, otherY, isOpen)
				assert.are.equal(there, LineOfSight.isClear(otherX, otherY, x, y, isOpen))
			end
		end
	end)

	it("tells of the tiles it passes", function()
		local passed = {}
		LineOfSight.isClear(1, 1, 3, 1, grid({ "..." }), function(x)
			table.insert(passed, x)
		end)

		assert.are.same({ 1, 2, 3 }, passed)
	end)
end)
