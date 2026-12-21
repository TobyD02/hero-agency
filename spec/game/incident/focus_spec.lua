local Attack = require("game.incident.attack")
local Focus = require("game.people.focus")
local testHeroes = require("spec.heroes")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")

---@param abilities AbilityId[]?
---@return Unit
local function unit(abilities)
	return Unit.new(Vec2.new(1, 1), testHeroes.profile(nil, abilities))
end

--- Never avoided
---@return number
local function hits()
	return 1
end

--- Always avoided
---@return number
local function misses()
	return 0
end

---@param spender Unit
local function drain(spender)
	spender:getFocus():spend(spender:getFocus():get())
end

describe("Focus", function()
	it("grows with the average of the stats", function()
		assert.are.same({ 100, 6 }, { Focus.derive(testHeroes.profile().person.stats) })
		assert.are.same({ 110, 6.6 }, { Focus.derive(testHeroes.profile({ strength = 16 }).person.stats) })
	end)

	it("is spent by an attack and comes back, to no more than it was", function()
		local attacker = unit()

		Attack.make(attacker, unit(), hits)
		assert.are.equal(84, attacker:getFocus():get())

		attacker:update(1)
		assert.are.equal(90, attacker:getFocus():get())
		attacker:update(10)
		assert.are.equal(100, attacker:getFocus():get())
	end)

	it("holds an attack back until there is enough", function()
		local attacker, target = unit(), unit()
		drain(attacker)

		assert.is_nil(Attack.make(attacker, target, hits))
		assert.are.equal(100, target:getHealth())

		attacker:update(3)
		assert.are.equal("hit", Attack.make(attacker, target, hits).kind)
	end)

	it("is spent by a block, and without it there is no block", function()
		local guard = unit()
		guard:getLoadout():choose("guard")

		assert.are.equal("blocked", Attack.make(unit(), guard, misses).kind)
		assert.are.equal(96, guard:getFocus():get())

		drain(guard)
		assert.are.equal(0.15, guard:getAvoidChance())
		assert.are.equal("miss", Attack.make(unit(), guard, misses).kind)
	end)

	it("is spent by healing, which waits without it", function()
		local Healing = require("game.incident.healing")
		--- Everyone is next to everyone
		local navigator = { walkingDistance = function() return 0 end, inReach = function() return true end }
		local healing, healer, friend = Healing.new(navigator --[[@as Navigator]]), unit(), unit()
		friend:takeDamage(50)

		healing:tend(healer, { friend }, 1)
		assert.are.same({ 58, 88 }, { friend:getHealth(), healer:getFocus():get() })

		drain(healer)
		healing:tend(healer, { friend }, 1)
		assert.are.equal(58, friend:getHealth())
	end)
end)
