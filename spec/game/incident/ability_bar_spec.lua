local AbilityBar = require("game.incident.ability_bar")
local testHeroes = require("spec.heroes")

local WIDTH, HEIGHT = 800, 600

describe("AbilityBar", function()
	local bar = AbilityBar.new(WIDTH, HEIGHT)
	local abilities = testHeroes.profile(nil, { "basic_strike", "guard", "first_aid" }).abilities

	it("puts fighting abilities in a row above those for support", function()
		assert.are.equal("basic_strike", bar:abilityAt(abilities, 350, 490))
		assert.are.equal("guard", bar:abilityAt(abilities, 450, 490))
		assert.are.equal("first_aid", bar:abilityAt(abilities, 400, 520))
	end)

	it("has nothing anywhere else", function()
		assert.is_nil(bar:abilityAt(abilities, 400, 560))
		assert.is_nil(bar:abilityAt(abilities, 100, 490))
	end)
end)
