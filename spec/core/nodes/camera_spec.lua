local Camera = require("core.nodes.camera")

describe("Camera", function()
	local cases = {
		{ name = "starts showing the area as it is", window = { 100, 50 }, screen = { 30, 40 }, world = { 30, 40 } },
		{ name = "zooms in for a bigger window", window = { 200, 100 }, screen = { 200, 100 }, world = { 100, 50 } },
		{ name = "zooms out for a smaller one", window = { 50, 25 }, screen = { 50, 25 }, world = { 100, 50 } },
		{ name = "shows more at the sides of a wide window", window = { 300, 100 }, screen = { 0, 0 }, world = { -25, 0 } },
		{ name = "shows more above and below in a tall one", window = { 100, 150 }, screen = { 0, 0 }, world = { 0, -50 } },
	}

	for _, case in ipairs(cases) do
		it(case.name, function()
			local camera = Camera.new(100, 50)
			camera:resize(unpack(case.window))

			assert.are.same(case.world, { camera:toWorld(unpack(case.screen)) })
			assert.are.same(case.screen, { camera:toScreen(unpack(case.world)) })
		end)
	end
end)
