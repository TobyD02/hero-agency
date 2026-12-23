local CooldownSweep = require("game.incident.cooldown_sweep")

describe("CooldownSweep", function()
	it("covers the whole icon after a use", function()
		local from, to = CooldownSweep.angles(1)

		assert.are.near(-math.pi / 2, from, 1e-9)
		assert.are.near(math.pi * 1.5, to, 1e-9)
	end)

	it("uncovers it clockwise from the top", function()
		local from, to = CooldownSweep.angles(0.25)

		assert.are.near(math.pi, from, 1e-9)
		assert.are.near(math.pi * 1.5, to, 1e-9)
	end)
end)
