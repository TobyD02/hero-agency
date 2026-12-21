local testHeroes = require("spec.heroes")

describe("Profile", function()
	it("plays an average hero with 100 health, 5 tiles a second and a punch of 12", function()
		local profile = testHeroes.profile()

		assert.are.same({ 100, 5, 12, 8, 0.15 }, {
			profile.health,
			profile.speed,
			profile.damage,
			profile.healRate,
			profile.avoidChance,
		})
	end)

	it("works each number out from its stat", function()
		local profile = testHeroes.profile({ strength = 15, dexterity = 8, constitution = 12, wisdom = 5 })

		assert.are.equal(120, profile.health)
		assert.are.equal(4.8, profile.speed)
		assert.are.equal(18, profile.damage)
		assert.are.equal(4, profile.healRate)
	end)

	it("lets a hero do only what their abilities allow", function()
		local profile = testHeroes.profile(nil, { "basic_strike" })

		assert.are.equal(6, profile.damage)
		assert.is_nil(profile.healRate)
		assert.is_nil(profile.guardedAvoidChance)
	end)

	it("takes defence from Dexterity or from toughness, whichever is better", function()
		assert.are.equal(0.3, testHeroes.profile({ dexterity = 20 }).avoidChance)
		assert.are.equal(0.24, testHeroes.profile({ strength = 14, constitution = 18 }).avoidChance)
	end)

	it("triples the chance when guarding", function()
		assert.near(0.45, testHeroes.profile().guardedAvoidChance, 1e-9)
	end)

	it("caps the chance, guarding or not", function()
		local profile = testHeroes.profile({ dexterity = 40 })

		assert.are.equal(0.5, profile.avoidChance)
		assert.are.equal(0.75, profile.guardedAvoidChance)
	end)
end)
