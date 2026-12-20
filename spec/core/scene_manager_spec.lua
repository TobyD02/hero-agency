local SceneManager = require("core.scene_manager")
local Scene = require("core.nodes.scene")

describe("SceneManager input", function()
	local cases = {
		mousepressed = { 10, 20, 1 },
		mousereleased = { 10, 20, 2 },
		mousemoved = { 10, 20, -1, 3 },
		wheelmoved = { 0, -1 },
		keypressed = { "space" },
	}

	for name, args in pairs(cases) do
		it("forwards " .. name .. " to the current scene", function()
			local manager = SceneManager.new()
			local scene = Scene.new()
			local handler = spy.on(scene, name)
			manager:load(scene)

			manager[name](manager, unpack(args))

			assert.spy(handler).was.called_with(scene, unpack(args))
		end)

		it("ignores " .. name .. " with no scene loaded", function()
			local manager = SceneManager.new()

			assert.has_no_error(function()
				manager[name](manager, unpack(args))
			end)
		end)
	end
end)
