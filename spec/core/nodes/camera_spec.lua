local Camera = require("core.nodes.camera")
local Rect = require("core.math.rect")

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

	it("keeps to the nearest step of scale", function()
		local camera = Camera.new(100, 50, 0.5)
		for _, case in ipairs({ { 100, 1 }, { 97, 1 }, { 130, 1.5 }, { 75, 1 }, { 10, 0.5 } }) do
			camera:resize(case[1], case[1] / 2)

			assert.are.equal(case[2], camera:getScale())
		end
	end)

	it("zooms out a step at a time, and back no closer than fits", function()
		local camera = Camera.new(100, 50, 0.5)
		camera:resize(150, 75)

		for _, case in ipairs({ { -1, 1 }, { -1, 0.5 }, { -1, 0.5 }, { 1, 1 }, { 5, 1.5 } }) do
			camera:zoom(case[1])

			assert.are.equal(case[2], camera:getScale())
		end
	end)

	it("answers the first zoom in after the window has shrunk", function()
		local camera = Camera.new(100, 50, 0.5)
		camera:resize(200, 100)
		camera:zoom(-3)
		camera:resize(150, 75)

		camera:zoom(1)

		assert.are.equal(1, camera:getScale())
	end)

	it("does not zoom without a step", function()
		local camera = Camera.new(100, 50)

		camera:zoom(-1)

		assert.are.equal(1, camera:getScale())
	end)

	it("pans what is shown", function()
		local camera = Camera.new(100, 50)
		camera:pan(10, -5)

		assert.are.same({ 10, -5 }, { camera:toWorld(0, 0) })
	end)

	it("keeps its position inside its limits", function()
		local camera = Camera.new(100, 50)
		camera:setLimits(Rect.new(0, 0, 200, 80))

		camera:pan(500, 500)
		assert.are.same({ 200, 80 }, { camera:getPosition():xy() })

		camera:centreOn(-10, 30)
		assert.are.same({ 0, 30 }, { camera:getPosition():xy() })
	end)

	it("says what part of the world it shows", function()
		local camera = Camera.new(100, 50)
		camera:resize(200, 100)
		camera:centreOn(10, 20)

		assert.are.same({ -40, -5, 100, 50 }, { camera:getView():getValues() })
	end)
end)
