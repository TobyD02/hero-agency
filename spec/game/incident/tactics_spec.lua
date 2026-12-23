local heroes = require("spec.heroes")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")

describe("A unit's list of actions", function()
	---@param priorities ActionPriorities?
	---@return Unit
	local function guardian(priorities)
		local unit = Unit.new(Vec2.new(1, 1), heroes.profile(nil, { "punch", "guard", "first_aid" }))
		if priorities then
			unit:getTactics():setAll(priorities)
		end
		return unit
	end

	it("starts a hero saving, then attacking, then reviving and healing", function()
		assert.are.same({ "save", "attack", "revive", "heal", "explore" }, guardian():getTactics():getActions(true))
	end)

	it("goes by the numbers, and left to right for the same one", function()
		local tactics = guardian({ revive = 4, heal = 2, attack = 1, save = 2 }):getTactics()

		assert.are.same({ "attack", "heal", "save", "revive" }, tactics:getActions(true))
	end)

	it("puts attack first when ready and block first when not, with the two level", function()
		local tactics = guardian({ block = 2, attack = 2, save = 2 }):getTactics()

		assert.is_true(tactics:takesTurns())
		assert.are.same({ "attack", "block", "save" }, tactics:getActions(true))
		assert.are.same({ "block", "attack", "save" }, tactics:getActions(false))
	end)

	it("goes after no enemies with attack off", function()
		assert.is_true(guardian({ block = 1 }):getTactics():isHoldingBack())
		assert.is_false(guardian({ attack = 4 }):getTactics():isHoldingBack())
	end)

	it("guards only while blocking", function()
		local unit = guardian({ block = 1 })
		assert.is_false(unit:isGuarding())

		unit:setDoing("block")
		assert.is_true(unit:isGuarding())
	end)
end)
