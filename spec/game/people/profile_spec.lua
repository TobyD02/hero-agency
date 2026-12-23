local testHeroes = require("spec.heroes")

--- The strength of each ability of a profile, by its ID
---@param profile Profile
---@return table<AbilityId, number>
local function strengths(profile)
	local found = {}
	for _, ability in ipairs(profile.abilities) do
		found[ability.id] = ability.strength
	end
	return found
end

describe("Profile", function()
	it("plays an average hero with 100 health and 5 tiles a second", function()
		local profile = testHeroes.profile()

		assert.are.same({ 100, 5, 0.15 }, { profile.health, profile.speed, profile.avoidChance })
		assert.are.same({ basic_sneak = 4, basic_strike = 6, punch = 15, guard = 2, first_aid = 0, field_medicine = 12 }, strengths(profile))
	end)

	it("works each number out from its stat", function()
		local stats = { strength = 15, dexterity = 8, constitution = 12, wisdom = 5 }
		local profile = testHeroes.profile(stats)

		assert.are.equal(120, profile.health)
		assert.are.equal(4.8, profile.speed)
		assert.are.equal(22.5, strengths(profile).punch)
		assert.are.equal(6, strengths(profile).field_medicine)
	end)

	it("takes defence from Dexterity or from toughness, whichever is better", function()
		assert.are.equal(0.3, testHeroes.profile({ dexterity = 20 }).avoidChance)
		assert.are.equal(0.24, testHeroes.profile({ strength = 14, constitution = 18 }).avoidChance)
	end)

	it("caps the chance", function()
		assert.are.equal(0.5, testHeroes.profile({ dexterity = 40 }).avoidChance)
	end)
end)
