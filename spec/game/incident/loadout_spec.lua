local Loadout = require("game.incident.loadout")
local testHeroes = require("spec.heroes")

describe("Loadout", function()
	local abilities, loadout

	before_each(function()
		abilities = testHeroes.profile(nil, { "basic_strike", "punch", "guard", "first_aid", "bandage" }).abilities
		loadout = Loadout.new(abilities)
	end)

	it("starts with the strongest attack and support", function()
		assert.are.equal("punch", loadout:getActive("fight").id)
		assert.are.equal("bandage", loadout:getActive("support").id)
	end)

	it("puts a chosen ability in use for its job", function()
		assert.is_true(loadout:choose("guard"))
		assert.is_true(loadout:choose("first_aid"))

		assert.are.equal("guard", loadout:getActive("fight").id)
		assert.are.equal("first_aid", loadout:getActive("support").id)
		assert.is_false(loadout:choose("haymaker"))
	end)

	it("goes back to the strongest attack when one is needed", function()
		loadout:choose("basic_strike")
		loadout:chooseAttack()
		assert.are.equal("basic_strike", loadout:getActive("fight").id)

		loadout:choose("guard")
		loadout:chooseAttack()
		assert.are.equal("punch", loadout:getActive("fight").id)
	end)

	it("has nothing to support with without a support ability", function()
		assert.is_nil(Loadout.new({ abilities[1] }):getActive("support"))
	end)

	it("caps the chance of avoiding a hit while guarding", function()
		local guard = abilities[3]

		assert.are.equal(0.3, Loadout.guardedChance(0.15, guard))
		assert.are.equal(0.75, Loadout.guardedChance(0.5, guard))
	end)
end)
