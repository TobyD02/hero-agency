local CallColour = require("game.agency.call_colour")

describe("CallColour", function()
	it("is yellow when new, orange halfway and red at the end", function()
		assert.are.same({ 1, 0.9, 0.2 }, CallColour.forShare(1))
		assert.are.same({ 1, 0.55, 0.1 }, CallColour.forShare(0.5))
		assert.are.same({ 0.9, 0.1, 0.1 }, CallColour.forShare(0))
	end)

	it("blends between them, and stays within them", function()
		local between = CallColour.forShare(0.25)
		assert.are.near(0.95, between[1], 1e-9)
		assert.are.same(CallColour.forShare(0), CallColour.forShare(-3))
		assert.are.same(CallColour.forShare(1), CallColour.forShare(7))
	end)

	it("measures the share of time left in a call", function()
		local call = { id = 1, difficulty = 1, kind = "mugging", seed = 1, x = 0, y = 0, arrivedAt = 100, expiresAt = 200 }

		assert.are.equal(1, CallColour.shareLeft(call, 100))
		assert.are.equal(0.25, CallColour.shareLeft(call, 175))
		assert.are.equal(0, CallColour.shareLeft(call, 250))
	end)
end)
