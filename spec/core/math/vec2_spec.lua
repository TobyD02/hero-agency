local Vec2 = require("core.math.vec2")

describe("Vec2", function()
	it("adds component by component", function()
		assert.is_true(Vec2.new(1, 2) + Vec2.new(3, 4) == Vec2.new(4, 6))
	end)

	it("moves in place", function()
		local position = Vec2.new(1, 2)
		position:move(2, -1)
		assert.are.same({ 3, 1 }, { position:xy() })
	end)
end)
