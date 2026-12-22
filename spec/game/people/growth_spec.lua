local Growth = require("game.people.growth")
local Generator = require("game.people.generator")
local Random = require("core.random")
local config = require("game.config.growth")

---@return Person
local function newPerson()
	return Generator.generate(1, Random.new(3):asFunction())[1]
end

describe("Growth", function()
	it("starts a person at level 1 with nothing gained or to spend", function()
		local person = newPerson()

		assert.are.equal(1, person.level)
		assert.are.equal(0, person.experience)
		assert.are.equal(0, person.unspentPoints)
	end)

	it("takes a person up a level once they have enough, keeping the rest", function()
		local person = newPerson()

		assert.are.equal(0, Growth.gain(person, Growth.needed(1) - 1))
		assert.are.equal(1, Growth.gain(person, 6))

		assert.are.equal(2, person.level)
		assert.are.equal(5, person.experience)
		assert.are.equal(config.pointsPerLevel, person.unspentPoints)
	end)

	it("can take a person up several levels at once", function()
		local person = newPerson()

		assert.are.equal(2, Growth.gain(person, Growth.needed(1) + Growth.needed(2)))

		assert.are.equal(3, person.level)
		assert.are.equal(2 * config.pointsPerLevel, person.unspentPoints)
	end)

	it("stops at the last level", function()
		local person = newPerson()

		assert.are.equal(config.mostLevel - 1, Growth.gain(person, 1000000))
		assert.are.equal(0, Growth.gain(person, 1000000))

		assert.are.equal(config.mostLevel, person.level)
		assert.are.equal(0, person.experience)
	end)

	it("spends a point on a stat, only while there is one", function()
		local person = newPerson()
		local strength = person.stats.strength
		person.unspentPoints = 1

		assert.is_true(Growth.spend(person, "strength"))
		assert.is_false(Growth.spend(person, "strength"))

		assert.are.equal(strength + 1, person.stats.strength)
		assert.are.equal(0, person.unspentPoints)
	end)
end)
