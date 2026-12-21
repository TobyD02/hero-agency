local UiLayer = require("core.ui.ui_layer")

describe("UiLayer", function()
	it("grows with a window bigger than its design", function()
		local ui = UiLayer.new(100, 50, 12)
		ui:resize(300, 100)

		assert.are.same({ 150, 50 }, { ui:getSize() })
		assert.are.same({ 10, 20 }, { ui:fromScreen(20, 40) })
	end)

	it("does not shrink in a smaller window", function()
		local ui = UiLayer.new(100, 50, 12)
		ui:resize(50, 25)

		assert.are.same({ 50, 25 }, { ui:getSize() })
		assert.are.same({ 20, 10 }, { ui:fromScreen(20, 10) })
	end)
end)
