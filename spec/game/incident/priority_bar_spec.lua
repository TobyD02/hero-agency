local PriorityBar = require("game.incident.priority_bar")

local WIDTH, HEIGHT = 800, 600

describe("PriorityBar", function()
	local bar = PriorityBar.new(WIDTH, HEIGHT)

	it("offers each priority in a row at the bottom of the window", function()
		assert.are.equal("fight", bar:priorityAt(290, 560))
		assert.are.equal("support", bar:priorityAt(400, 560))
		assert.are.equal("objective", bar:priorityAt(510, 560))
		assert.is_nil(bar:priorityAt(400, 500))
	end)

	it("covers only its buttons", function()
		assert.is_true(bar:covers(400, 560))
		assert.is_false(bar:covers(100, 560))
	end)

	it("names the key and counts the heroes on a button", function()
		assert.are.equal("2: Support (3)", PriorityBar.describe("Support", "2", 3))
		assert.are.equal("2: Support", PriorityBar.describe("Support", "2", 0))
		assert.are.equal("Support", PriorityBar.describe("Support", nil, 0))
	end)
end)
