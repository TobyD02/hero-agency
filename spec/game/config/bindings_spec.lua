local bindings = require("game.config.bindings")

describe("bindings", function()
	it("gives each input only one command", function()
		local taken = {}

		for _, binding in ipairs(bindings) do
			local input = table.concat({
				binding.key or binding.wheel or binding.button,
				binding.key and "key" or binding.wheel and "wheel" or binding.gesture or "click",
				binding.modifier or "",
			}, " ")

			assert(not taken[input], input .. " is bound twice")
			taken[input] = true
		end
	end)
end)
