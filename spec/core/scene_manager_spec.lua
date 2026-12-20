local Input = require("core.input.input")
local SceneManager = require("core.scene_manager")
local Scene = require("core.nodes.scene")

---@return SceneManager
local function newManager()
	local bindings = {
		{ command = "travel", button = 1, gesture = "press" },
		{ command = "select", button = 1 },
		{ command = "pause", key = "space" },
	}
	return SceneManager.new(Input.new(bindings, function()
		return false
	end))
end

describe("SceneManager input", function()
	local cases = {
		mousemoved = { 10, 20, -1, 3 },
		wheelmoved = { 0, -1 },
	}

	for name, args in pairs(cases) do
		it("forwards " .. name .. " to the current scene", function()
			local manager = newManager()
			local scene = Scene.new()
			local handler = spy.on(scene, name)
			manager:load(scene)

			manager[name](manager, unpack(args))

			assert.spy(handler).was.called_with(scene, unpack(args))
		end)

		it("ignores " .. name .. " with no scene loaded", function()
			local manager = newManager()

			assert.has_no_error(function()
				manager[name](manager, unpack(args))
			end)
		end)
	end

	it("gives the current scene the command for a key", function()
		local manager = newManager()
		local scene = Scene.new()
		local handler = spy.on(scene, "command")
		manager:load(scene)

		manager:keypressed("space")

		assert.spy(handler).was.called_with(scene, { name = "pause", x = 0, y = 0, fromX = 0, fromY = 0 })
	end)

	it("ignores a command with no scene loaded", function()
		assert.has_no_error(function()
			newManager():keypressed("space")
		end)
	end)

	it("drops a held button when the scene changes", function()
		local manager = newManager()
		local first, second = Scene.new(), Scene.new()
		first.command = function()
			manager:load(second)
		end
		local handler = spy.on(second, "command")
		manager:load(first)

		manager:mousepressed(10, 20, 1)
		manager:mousereleased(10, 20, 1)

		assert.spy(handler).was.called(0)
	end)
end)
