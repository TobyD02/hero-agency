local heroes = require("spec.heroes")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")

describe("A unit's list of actions", function()
	---@return Unit
	local function guardian()
		local character = heroes.profile(nil, { "punch", "guard", "first_aid" })
		return Unit.new(Vec2.new(1, 1), character)
	end

	it("attacks to fight, with the attack in use", function()
		assert.are.same({ "attack" }, guardian():getTactics():getActions())
	end)

	it("blocks in place of attacking with a defensive ability in use", function()
		local unit = guardian()
		unit:getLoadout():choose("guard")

		assert.are.same({ "block" }, unit:getTactics():getActions())
		assert.is_true(unit:isGuarding())
	end)

	it("revives before healing to support", function()
		local unit = guardian()
		unit:setPriority("support")

		assert.are.same({ "revive", "heal" }, unit:getTactics():getActions())
		assert.is_true(unit:getTactics():isSupporting())
	end)

	it("saves before fighting with the objective", function()
		local unit = guardian()
		unit:setPriority("objective")

		assert.are.same({ "save", "attack" }, unit:getTactics():getActions())
		assert.is_false(unit:getTactics():isSupporting())
	end)
end)
