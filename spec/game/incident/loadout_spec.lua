local Loadout = require("game.incident.loadout")
local testHeroes = require("spec.heroes")

describe("Loadout", function()
	local abilities, loadout

	before_each(function()
		abilities = testHeroes.profile(nil, { "basic_strike", "punch", "guard", "first_aid", "bandage" }).abilities
		loadout = Loadout.new(abilities)
	end)

	it("starts with the strongest of each kind", function()
		assert.are.equal("punch", loadout:getActive("attack").id)
		assert.are.equal("guard", loadout:getActive("block").id)
		assert.are.equal("bandage", loadout:getActive("support").id)
	end)

	it("puts a chosen ability in use for its job", function()
		assert.is_true(loadout:choose("basic_strike"))
		assert.is_true(loadout:choose("first_aid"))

		assert.are.equal("basic_strike", loadout:getAbility("attack").id)
		assert.are.equal("first_aid", loadout:getAbility("revive").id)
		assert.are.equal("guard", loadout:getAbility("block").id)
		assert.is_false(loadout:choose("haymaker"))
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
