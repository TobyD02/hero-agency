local Input = require("core.input.input")
local SceneManager = require("core.scene_manager")
local Scene = require("core.nodes.scene")

---@param appCommands table<string, fun()>?
---@return SceneManager
local function newManager(appCommands)
	local bindings = {
		{ command = "travel", button = 1, gesture = "press" },
		{ command = "select", button = 1 },
		{ command = "pause", key = "space" },
		{ command = "zoom_out", wheel = "down" },
	}
	local input = Input.new(bindings, function()
		return false
	end)
	return SceneManager.new(input, appCommands)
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

	it("gives the current scene the command for a turn of the wheel", function()
		local manager = newManager()
		local scene = Scene.new()
		local handler = spy.on(scene, "command")
		manager:load(scene)

		manager:wheelmoved(0, 0)
		manager:wheelmoved(0, -1)

		assert.spy(handler).was.called(1)
		assert.spy(handler).was.called_with(scene, { name = "zoom_out", x = 0, y = 0, fromX = 0, fromY = 0 })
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

describe("SceneManager window size", function()
	it("tells the current scene of a new size, and each scene loaded after", function()
		local manager, first, second = newManager(), Scene.new(), Scene.new()
		local firstResize, secondResize = spy.on(first, "resize"), spy.on(second, "resize")
		manager:load(first)

		manager:resize(300, 200)
		manager:load(second)

		assert.spy(firstResize).was.called_with(first, 300, 200)
		assert.spy(secondResize).was.called_with(second, 300, 200)
	end)

	it("keeps an app command from the scene", function()
		local run = spy.new(function() end)
		local manager = newManager({ pause = run --[[@as fun()]] })
		local scene = Scene.new()
		local handler = spy.on(scene, "command")
		manager:load(scene)

		manager:keypressed("space")

		assert.spy(run).was.called(1)
		assert.spy(handler).was.called(0)
	end)
end)
