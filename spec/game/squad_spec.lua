local Squad = require("game.squad")

describe("Squad", function()
	it("is down only once every member is", function()
		local squad = Squad.new(2)

		squad:getMembers()[1].health = 0
		assert.is_false(squad:isDown())

		squad:getMembers()[2].health = 0
		assert.is_true(squad:isDown())
	end)

	it("revives and fully heals every member", function()
		local squad = Squad.new(2)
		squad:getMembers()[1].health = 0
		squad:getMembers()[2].health = 10

		squad:restore()

		assert.are.same({ { health = 100 }, { health = 100 } }, squad:getMembers())
	end)
end)
