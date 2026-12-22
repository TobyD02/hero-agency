local Advice = require("game.people.advice")
local testHeroes = require("spec.heroes")

describe("Advice", function()
	---@param abilities AbilityId[]
	---@return Person
	local function person(abilities)
		return testHeroes.profile(nil, abilities).person
	end

	it("suggests a healer's abilities and the stats that scale theirs", function()
		local healer = person({ "basic_strike", "mending_touch" })

		assert.is_true(Advice.suits(healer, "bandage"))
		assert.is_false(Advice.suits(healer, "punch"))
		assert.are.same({ wisdom = true, charisma = true }, Advice.stats(healer))
	end)

	it("follows the stat behind a damage hero's attack", function()
		local damage = person({ "basic_strike", "shock_palm" })

		assert.are.same({ strength = true, dexterity = true, intelligence = true }, Advice.stats(damage))
	end)

	it("words the hint", function()
		assert.are.equal(
			"Tank: raise Constitution, and look for defensive or support abilities.",
			Advice.describe(person({ "basic_strike", "iron_guard" }))
		)
	end)
end)
