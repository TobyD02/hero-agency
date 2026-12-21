local testHeroes = require("spec.heroes")

describe("Profile", function()
	it("plays an average hero with 100 health, 5 tiles a second and a punch of 12", function()
		local profile = testHeroes.profile()

		assert.are.same({ 100, 5, 12, 8, 0.5 }, {
			profile.health,
			profile.speed,
			profile.damage,
			profile.healRate,
			profile.blockReduction,
		})
	end)

	it("works each number out from its stat", function()
		local profile = testHeroes.profile({ strength = 15, dexterity = 8, constitution = 12, wisdom = 5 })

		assert.are.equal(120, profile.health)
		assert.are.equal(4.8, profile.speed)
		assert.are.equal(18, profile.damage)
		assert.are.equal(4, profile.healRate)
		assert.are.equal(0.6, profile.blockReduction)
	end)

	it("never blocks more than three quarters of a hit", function()
		assert.are.equal(0.75, testHeroes.profile({ constitution = 20 }).blockReduction)
	end)
end)
