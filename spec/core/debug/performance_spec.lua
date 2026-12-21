local Performance = require("core.debug.performance")

describe("Performance", function()
	it("shows the frame rate and memory in use", function()
		local shown = {}
		local gui = {
			Text = function(text)
				shown[#shown + 1] = text
			end,
		}
		local performance = Performance.new({
			fps = function()
				return 60
			end,
			luaMemory = function()
				return 2560
			end,
			textureMemory = function()
				return 3 * 1024 * 1024
			end,
		})

		performance:draw(gui --[[@as OverlayGui]])

		assert.are.same({ "FPS: 60", "Lua memory: 2.5 MB", "Texture memory: 3.00 MB" }, shown)
	end)
end)
