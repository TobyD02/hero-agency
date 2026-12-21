local testHeroes = require("spec.heroes")

describe("Squad", function()
	it("is down only once every member is", function()
		local squad = testHeroes.squad(2)

		squad:getMembers()[1].health = 0
		assert.is_false(squad:isDown())

		squad:getMembers()[2].health = 0
		assert.is_true(squad:isDown())
	end)

	it("revives and fully heals every member", function()
		local squad = testHeroes.squad(2)
		squad:getMembers()[1].health = 0
		squad:getMembers()[2].health = 10

		squad:restore()

		for _, member in ipairs(squad:getMembers()) do
			assert.are.equal(100, member.health)
		end
	end)
end)
