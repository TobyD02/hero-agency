local testHeroes = require("spec.heroes")
local Squad = require("game.squad")

describe("Squad", function()
	it("starts with what each member has left, and says what they end with", function()
		local squad = Squad.new({ testHeroes.profile() }, { 0.5 })

		assert.are.equal(50, squad:getMembers()[1].health)
		assert.are.equal(400, squad:getMembers()[1].focus)
		assert.are.same({ { id = 1, health = 0.5 } }, squad:getStates())
		squad:getMembers()[1].focus = 100

		squad:resupply()

		assert.are.same({ { id = 1, health = 1 } }, squad:getStates())
		assert.are.equal(400, squad:getMembers()[1].focus)
	end)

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
