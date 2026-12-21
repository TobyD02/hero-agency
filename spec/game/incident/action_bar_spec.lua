local ActionBar = require("game.incident.action_bar")

local WIDTH, HEIGHT = 800, 600

describe("ActionBar", function()
	local bar = ActionBar.new(WIDTH, HEIGHT)

	it("offers each action in a row at the bottom of the window", function()
		assert.are.equal("attack", bar:actionAt(290, 560))
		assert.are.equal("block", bar:actionAt(400, 560))
		assert.are.equal("heal", bar:actionAt(510, 560))
		assert.is_nil(bar:actionAt(400, 500))
	end)

	it("covers only its buttons", function()
		assert.is_true(bar:covers(400, 560))
		assert.is_false(bar:covers(100, 560))
	end)

	it("names the key and counts the heroes on a button", function()
		assert.are.equal("2: Block (3)", ActionBar.describe("Block", "2", 3))
		assert.are.equal("2: Block", ActionBar.describe("Block", "2", 0))
		assert.are.equal("Block", ActionBar.describe("Block", nil, 0))
	end)
end)
