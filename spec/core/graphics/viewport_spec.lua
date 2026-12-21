local Viewport = require("core.graphics.viewport")

describe("Viewport", function()
	local cases = {
		{ name = "starts at the picture's size", window = nil, point = { 30, 40 }, expected = { 30, 40 } },
		{ name = "scales up", window = { 200, 100 }, point = { 200, 100 }, expected = { 100, 50 } },
		{ name = "scales down by a fraction", window = { 75, 37.5 }, point = { 75, 37.5 }, expected = { 100, 50 } },
		{ name = "leaves bars at the sides", window = { 300, 100 }, point = { 50, 0 }, expected = { 0, 0 } },
		{ name = "leaves bars above and below", window = { 100, 150 }, point = { 0, 50 }, expected = { 0, 0 } },
		{ name = "puts a point on a bar outside", window = { 300, 100 }, point = { 0, 0 }, expected = { -25, 0 } },
	}

	for _, case in ipairs(cases) do
		it(case.name, function()
			local viewport = Viewport.new(100, 50)
			if case.window then
				viewport:resize(unpack(case.window))
			end

			assert.are.same(case.expected, { viewport:toPicture(unpack(case.point)) })
		end)
	end
end)
