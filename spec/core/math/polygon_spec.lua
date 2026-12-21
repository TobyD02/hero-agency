local Polygon = require("core.math.polygon")

describe("Polygon", function()
	-- An L shape
	local shape = {
		{ x = 0, y = 0 },
		{ x = 10, y = 0 },
		{ x = 10, y = 4 },
		{ x = 4, y = 4 },
		{ x = 4, y = 10 },
		{ x = 0, y = 10 },
	}

	it("says which points are inside", function()
		assert.is_true(Polygon.contains(shape, 2, 2))
		assert.is_true(Polygon.contains(shape, 8, 2))
		assert.is_true(Polygon.contains(shape, 2, 8))
	end)

	it("says which points are outside, including in the notch", function()
		assert.is_false(Polygon.contains(shape, 8, 8))
		assert.is_false(Polygon.contains(shape, -1, 2))
		assert.is_false(Polygon.contains(shape, 2, 11))
	end)

	it("finds its bounding box", function()
		assert.are.same({ 0, 0, 10, 10 }, { Polygon.bounds(shape) })
	end)
end)
