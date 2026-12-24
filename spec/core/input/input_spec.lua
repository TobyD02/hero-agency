local Input = require("core.input.input")

---@type Binding[]
local BINDINGS = {
	{ command = "travel", button = 1, gesture = "press" },
	{ command = "select", button = 1 },
	{ command = "toggle", button = 1, modifier = "shift" },
	{ command = "box", button = 1, gesture = "drag" },
	{ command = "grab", button = 3, gesture = "drag" },
	{ command = "pause", key = "space" },
	{ command = "cancel", key = "escape" },
}

describe("Input", function()
	local held, input

	before_each(function()
		held = {}
		input = Input.new(BINDINGS, function(...)
			for _, key in ipairs({ ... }) do
				if held[key] then
					return true
				end
			end
			return false
		end)
	end)

	---@param command Command?
	---@return string?
	local function nameOf(command)
		return command and command.name
	end

	it("gives a key's command where the pointer is", function()
		input:mousemoved(30, 40)

		assert.are.same({ name = "pause", x = 30, y = 40, fromX = 30, fromY = 40 }, input:keypressed("space"))
	end)

	it("gives nothing for an unbound key or button", function()
		assert.is_nil(input:keypressed("q"))
		assert.is_nil(input:mousepressed(0, 0, 2))
		assert.is_nil(input:mousereleased(0, 0, 2))
	end)

	it("gives a press command and then a click", function()
		assert.are.equal("travel", nameOf(input:mousepressed(10, 10, 1)))
		assert.are.equal("select", nameOf(input:mousereleased(16, 4, 1)))
	end)

	it("gives a drag once the pointer has travelled, with where it began", function()
		input:mousepressed(10, 10, 1)

		assert.are.same({ name = "box", x = 17, y = 10, fromX = 10, fromY = 10 }, input:mousereleased(17, 10, 1))
	end)

	it("prefers the binding whose modifier is held", function()
		held.rshift = true
		input:mousepressed(10, 10, 1)

		assert.are.equal("toggle", nameOf(input:mousereleased(10, 10, 1)))
	end)

	it("works whatever is held for a binding with no modifier", function()
		held.lshift = true

		assert.are.equal("pause", nameOf(input:keypressed("space")))
	end)

	it("says whether a command's key is held", function()
		assert.is_false(input:isHeld("pause"))

		held.space = true

		assert.is_true(input:isHeld("pause"))
		assert.is_false(input:isHeld("select"))
	end)

	it("gives nothing on release after a reset", function()
		input:mousepressed(10, 10, 1)
		input:reset()

		assert.is_nil(input:mousereleased(10, 10, 1))
	end)

	it("reports a drag only while it is under way", function()
		input:mousepressed(10, 10, 1)
		assert.is_nil(input:getDrag("box"))

		input:mousemoved(50, 60)
		assert.are.same({ 10, 10, 50, 60 }, { input:getDrag("box") })
		assert.is_nil(input:getDrag("select"))

		input:mousereleased(50, 60, 1)
		assert.is_nil(input:getDrag("box"))
	end)

	it("gives how far a drag has moved since last asked", function()
		input:mousepressed(10, 10, 3)
		input:mousemoved(12, 10)
		assert.is_nil(input:takeDrag("grab"))

		input:mousemoved(30, 15)
		assert.are.same({ 20, 5 }, { input:takeDrag("grab") })

		-- Still the same drag back where it began
		input:mousemoved(10, 10)
		assert.are.same({ -20, -5 }, { input:takeDrag("grab") })

		input:mousereleased(10, 10, 3)
		assert.is_nil(input:takeDrag("grab"))
	end)

	it("names what is bound to a command", function()
		assert.are.equal("Space", input:nameOf("pause"))
		assert.is_nil(input:nameOf("unbound"))
	end)

	it("describes the bindings, leaving out unbound commands", function()
		local help = input:describe({
			{ { command = "select", suffix = "a hero", text = "actions" } },
			{ { command = "box", text = "box" }, { command = "toggle", text = "add" } },
			{ { command = "missing", text = "nothing" } },
			{ { command = "pause", text = "pause" }, { command = "cancel", text = "stop" } },
		})

		assert.are.equal("Click a hero: actions\nDrag: box   Shift click: add\nSpace: pause   Esc: stop", help)
	end)

	it("names a run of commands by its first and last inputs", function()
		local help = input:describe({ { { command = "pause", last = "cancel", text = "pick" } } })

		assert.are.equal("Space to Esc: pick", help)
	end)
end)
