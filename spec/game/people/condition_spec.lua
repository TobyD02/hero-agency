local Condition = require("game.people.condition")
local config = require("game.config.people")
local testHeroes = require("spec.heroes")

describe("Condition", function()
	it("is full for someone who has not been on a mission", function()
		assert.are.equal(1, Condition.healthOf(testHeroes.profile().person, 500))
	end)

	it("comes back as time passes, to no more than full", function()
		local person = testHeroes.profile().person
		Condition.record(person, 0.25, 100)

		assert.are.equal(0.75, Condition.healthOf(person, 100 + config.healthRecoveryMinutes / 2))
		assert.are.equal(1, Condition.healthOf(person, 100 + config.healthRecoveryMinutes))
	end)
end)
