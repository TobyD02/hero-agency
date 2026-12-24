local Attack = require("game.incident.attack")
local Healing = require("game.incident.healing")
local Resources = require("game.people.resources")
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
---@param resource AbilityResource
---@return number
local function left(spender, resource)
	return spender:getEnergy():getPool(resource):get()
end

---@param spender Unit
---@param resource AbilityResource
local function drain(spender, resource)
	spender:getEnergy():getPool(resource):set(0)
end

--- Revives or else heals, as a supporting unit's list does, with everyone next to each other
---@return fun(healer: Unit, friends: Unit[]): CombatEvent?
local function healingAcrossAnyDistance()
	local navigator = { walkingDistance = function() return 0 end, inReach = function() return true end, stepAside = function() end }
	local safeSide = { approach = function() return true end }
	local groups = { isOwnConcern = function() return true end }
	local actions = {
		Healing.new(navigator --[[@as Navigator]], safeSide --[[@as SafeSide]], true, groups --[[@as Groups]]),
		Healing.new(navigator --[[@as Navigator]], safeSide --[[@as SafeSide]], false, groups --[[@as Groups]]),
	}

	--- One use, cooled down again by the next
	return function(healer, friends)
		healer:getEnergy():cool(10)
		for _, action in ipairs(actions) do
			local patient = action:choose(healer, friends, {})
			if patient then
				local event = action:perform(healer, patient, friends, {})
				return event
			end
		end
	end
end

describe("Stamina and Focus", function()
	it("grow with the physical stats and the mental ones", function()
		assert.are.same({ 100, 6, 400 }, { Resources.derive(testHeroes.profile().person.stats) })
		local stamina, recovery = Resources.derive(testHeroes.profile({ strength = 16 }).person.stats)
		assert.are.equal(120, stamina)
		assert.are.near(7.2, recovery, 0.001)
		assert.are.same({ 100, 6, 480 }, { Resources.derive(testHeroes.profile({ wisdom = 16 }).person.stats) })
	end)

	it("has Stamina come back, to no more than it was", function()
		local attacker = unit()

		Attack.make(attacker, unit(), hits)
		assert.are.equal(80, left(attacker, "stamina"))

		attacker:update(1)
		assert.are.equal(86, left(attacker, "stamina"))
		attacker:update(10)
		assert.are.equal(100, left(attacker, "stamina"))
	end)

	it("does not have Focus come back", function()
		local attacker = unit({ "basic_strike", "shock_palm" })

		Attack.make(attacker, unit(), hits)
		attacker:update(10)

		assert.are.equal(364, left(attacker, "focus"))
		assert.are.equal(100, left(attacker, "stamina"))
	end)

	it("holds an attack back until there is enough Stamina", function()
		local attacker, target = unit(), unit()
		drain(attacker, "stamina")

		assert.is_nil(Attack.make(attacker, target, hits))

		attacker:update(4)
		assert.are.equal("hit", Attack.make(attacker, target, hits).kind)
	end)

	it("falls back to an attack that takes Stamina once Focus runs out", function()
		local attacker = unit({ "basic_strike", "punch", "shock_palm" })
		drain(attacker, "focus")

		local event = assert(Attack.make(attacker, unit(), hits))

		assert.are.equal("Punch", event.ability)
		assert.are.equal(80, left(attacker, "stamina"))
	end)

	it("is spent by a block, and without it there is no block", function()
		local guard = unit()
		guard:setDoing("block")

		assert.are.equal("blocked", Attack.make(unit(), guard, misses).kind)
		assert.are.equal(96, left(guard, "stamina"))

		drain(guard, "stamina")
		assert.are.equal(0.15, guard:getAvoidChance())
		assert.are.equal("miss", Attack.make(unit(), guard, misses).kind)
	end)

	it("blocks with a guard that takes Stamina once Focus runs out", function()
		local guard = unit({ "basic_strike", "guard", "stone_skin" })
		guard:getLoadout():choose("stone_skin")
		guard:setDoing("block")
		drain(guard, "focus")

		assert.are.equal("blocked", Attack.make(unit(), guard, misses).kind)
		assert.are.equal(96, left(guard, "stamina"))
	end)

	it("spends Focus on healing, and without it can still revive but not heal", function()
		local heal, healer, friend = healingAcrossAnyDistance(), unit(), unit()
		friend:takeDamage(50)

		heal(healer, { friend })
		assert.are.same({ 62, 382 }, { friend:getHealth(), left(healer, "focus") })

		drain(healer, "focus")
		heal(healer, { friend })
		assert.are.equal(62, friend:getHealth())

		friend:takeDamage(100)
		for _ = 1, 10 do
			heal(healer, { friend })
		end
		assert.is_true(friend:isAlive())
	end)
end)
