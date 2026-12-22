local testHeroes = require("spec.heroes")

describe("Squad", function()
	it("is down only once every member is", function()
		local squad = testHeroes.squad(2)

		squad:getMembers()[1].health = 0
		assert.is_false(squad:isDown())

		squad:getMembers()[2].health = 0
		assert.is_true(squad:isDown())
	end)

	it("gives back half of each member's health at a supply stop, reviving the downed", function()
		local squad = testHeroes.squad(2)
		squad:getMembers()[1].health = 0
		squad:getMembers()[2].health = 10

		squad:resupply()

		assert.are.equal(50, squad:getMembers()[1].health)
		assert.are.equal(60, squad:getMembers()[2].health)

		squad:resupply()

		assert.are.equal(100, squad:getMembers()[2].health)
	end)
end)
