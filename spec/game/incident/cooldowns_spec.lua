local Cooldowns = require("game.incident.cooldowns")

---@return CharacterAbility
local function ability()
	return { id = "punch", name = "Punch", kind = "offensive", strength = 15, resource = "stamina", cost = 20, cooldown = 2 }
end

describe("Cooldowns", function()
	it("holds an ability back until its time has run", function()
		local cooldowns = Cooldowns.new()
		assert.is_true(cooldowns:isReady("punch"))
		assert.are.equal(0, cooldowns:getShare("punch"))

		cooldowns:start(ability())
		cooldowns:update(0.5)

		assert.is_false(cooldowns:isReady("punch"))
		assert.are.equal(0.75, cooldowns:getShare("punch"))
		assert.is_true(cooldowns:isReady("jab"))

		cooldowns:update(1.5)

		assert.is_true(cooldowns:isReady("punch"))
		assert.are.equal(0, cooldowns:getShare("punch"))
	end)
end)
