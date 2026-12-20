local ActionMenu = require("game.incident.action_menu")
local Constants = require("constants")

describe("ActionMenu", function()
	it("offers each action beside the hero", function()
		local menu = ActionMenu.new(100, 100, "attack")

		assert.are.equal("attack", menu:actionAt(130, 70))
		assert.are.equal("block", menu:actionAt(130, 100))
		assert.are.equal("heal", menu:actionAt(130, 130))
		assert.is_nil(menu:actionAt(100, 100))
	end)

	it("opens to the left at the right edge of the window", function()
		local x = Constants.WINDOW_WIDTH - 10
		local menu = ActionMenu.new(x, 100, "attack")

		assert.are.equal("block", menu:actionAt(x - 50, 100))
	end)
end)
