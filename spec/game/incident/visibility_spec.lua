local Layout = require("game.incident.layout")
local testHeroes = require("spec.heroes")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")
local Visibility = require("game.incident.visibility")
local Vision = require("game.incident.vision")

---@param x number
---@param y number
---@return Unit
local function unitAt(x, y)
	return Unit.new(Vec2.new(x, y), testHeroes.profile())
end

--- Two rows along a corridor, with a stub of wall between them
local ROWS = { "..#............", "..............." }

describe("Visibility", function()
	local layout, vision, member, visibility

	before_each(function()
		layout = Layout.new(ROWS)
		vision = Vision.new(layout, 10)
		member = unitAt(1, 1)
		visibility = Visibility.new(layout, vision, { member })
	end)

	it("sees no further than the range, in a straight line", function()
		assert.is_true(vision:canSee(1, 2, 11, 2))
		assert.is_false(vision:canSee(1, 2, 12, 2))
		assert.is_false(vision:canSee(1, 1, 4, 1))
	end)

	it("shares what any of its members sees", function()
		local other = unitAt(13, 1)
		assert.is_false(visibility:sees(other))

		local shared = Visibility.new(layout, vision, { member, unitAt(8, 1) })

		assert.is_true(shared:sees(other))
		assert.is_true(shared:canSee(member, other))
		assert.is_false(shared:canSee(other, member))
	end)

	it("keeps what it has seen as its members move on", function()
		member:follow({ Vec2.new(1, 2) })
		member:update(10)
		for x = 2, 15 do
			member:follow({ Vec2.new(x, 2) })
			member:update(10)
			visibility:update()
		end

		assert.is_true(visibility:isDiscovered(1, 2))
		assert.is_false(visibility:isInSight(1, 2))
		assert.is_true(visibility:isDiscovered(3, 1))
	end)

	it("lets only members plan over what has been discovered", function()
		assert.is_false(visibility:knows(member, 15, 2))
		assert.is_true(visibility:knows(unitAt(1, 2), 15, 2))
	end)

	it("sees nothing through a member who is down", function()
		member:takeDamage(member:getMaxHealth())
		visibility:update()

		assert.is_false(visibility:isInSight(2, 1))
		assert.is_true(visibility:isDiscovered(2, 1))
	end)
end)
