local Log = require("core.log")
local Outline = require("core.graphics.outline")

describe("Outline", function()
	local lines

	before_each(function()
		lines = {}
		Log.configure({
			level = "WARNING",
			output = function(line)
				table.insert(lines, line)
			end,
		})
	end)

	after_each(function()
		Log.configure({ output = function() end })
	end)

	it("gives the compiled shader", function()
		local shader = {}

		assert.are.equal(shader, Outline.compile(function()
			return shader
		end))
		assert.are.equal(0, #lines)
	end)

	it("warns and gives nothing when the shader fails to compile", function()
		local shader = Outline.compile(function()
			error("no shaders here")
		end)

		assert.is_nil(shader)
		assert.are.equal(1, #lines)
		assert.is_truthy(lines[1]:find("no shaders here", 1, true))
	end)
end)
