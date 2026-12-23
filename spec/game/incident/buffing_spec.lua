local heroes = require("spec.heroes")
local Attributes = require("game.incident.attributes")
local Boosts = require("game.incident.boosts")
local Buffing = require("game.incident.buffing")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")

local BUFFER = { "basic_strike", "guard", "first_aid", "taunt", "embolden", "clarity" }

---@param x number
---@param stats table<StatName, integer>?
---@param abilities AbilityId[]?
---@return Unit
local function unitAt(x, stats, abilities)
	return Unit.new(Vec2.new(x, 1), heroes.profile(stats, abilities))
end

--- A navigator for which everyone is as far off as they are apart along a line
local navigator = {
	walkingDistance = function(_, from, to, limit)
		local length = math.abs(from:getPosition():xy() - to:getPosition():xy())
		return length <= limit and length or nil
	end,
}
local visibility = {
	isRevealed = function()
		return true
	end,
}

---@param unit Unit
---@param id AbilityId
---@return CharacterAbility
local function ability(unit, id)
	for _, known in ipairs(unit:getLoadout():getAll()) do
		if known.id == id then
			return known
		end
	end
	error("no " .. id)
end

describe("buffs", function()
	local boosts, buffing

	before_each(function()
		boosts = Boosts.new()
		buffing = Buffing.new(navigator --[[@as Navigator]], visibility --[[@as Visibility]], boosts)
	end)

	it("gives one with a buff support, using it in place of a taunt", function()
		local unit = unitAt(1, nil, BUFFER)

		assert.are.equal(3, unit:getTactics():get("support"))
		assert.are.equal("embolden", unit:getLoadout():getActive("support").id)
	end)

	it("raises the strength of abilities that go by the stat", function()
		local unit, friend = unitAt(1, nil, BUFFER), unitAt(2)

		boosts:apply(friend, ability(unit, "embolden"))

		assert.are.equal(4, friend:getAttributes():getBonus("strength"))
		assert.are.near(15 * 1.4, friend:getEnergy():getUsable("attack").strength, 1e-9)
	end)

	it("adds up different buffs but not the same one", function()
		local unit, friend = unitAt(1, nil, BUFFER), unitAt(2)

		boosts:apply(friend, ability(unit, "embolden"))
		boosts:apply(friend, ability(unit, "embolden"))
		boosts:apply(friend, ability(unit, "clarity"))

		assert.are.equal(4, friend:getAttributes():getBonus("strength"))
		assert.are.equal(4, friend:getAttributes():getBonus("intelligence"))
	end)

	it("wears off, and is lost by going down", function()
		local unit, friend = unitAt(1, nil, BUFFER), unitAt(2)
		boosts:apply(friend, ability(unit, "embolden"))
		boosts:apply(unit, ability(unit, "embolden"))

		friend:takeDamage(friend:getHealth())
		boosts:update(1)
		assert.are.equal(0, friend:getAttributes():getBonus("strength"))
		assert.are.equal(4, unit:getAttributes():getBonus("strength"))

		boosts:update(ability(unit, "embolden").duration)
		assert.are.equal(0, unit:getAttributes():getBonus("strength"))
	end)

	it("goes to the nearest without it, itself first, for a cost", function()
		local unit, friend = unitAt(1, nil, BUFFER), unitAt(3)
		local friends, enemies = { friend, unit }, { unitAt(5) }
		local focus = unit:getEnergy():getPool("focus")
		local before = focus:get()

		assert.are.equal(unit, buffing:choose(unit, friends, enemies))
		buffing:perform(unit, unit)
		assert.is_nil(buffing:choose(unit, friends, enemies)) -- Cooling down
		unit:getEnergy():cool(ability(unit, "embolden").cooldown)

		assert.are.equal(friend, buffing:choose(unit, friends, enemies))
		assert.are.equal(before - ability(unit, "embolden").cost, focus:get())
	end)

	it("waits for a fight", function()
		local unit = unitAt(1, nil, BUFFER)

		assert.is_nil(buffing:choose(unit, { unit }, { unitAt(50) }))
	end)

	it("passes over those a mental stat would do nothing for", function()
		local unit = unitAt(1, nil, { "basic_strike", "clarity" })
		local friend = unitAt(2, nil, { "basic_strike" })

		assert.is_nil(buffing:choose(unit, { friend }, { unitAt(5) }))
	end)

	it("changes avoiding, speed and Stamina recovery in proportion", function()
		local attributes = Attributes.new(heroes.profile())
		local chance, speed = attributes:getAvoidChance(), attributes:getSpeed()

		attributes:setBonus({ dexterity = 5 })

		assert.is_true(math.abs(attributes:getAvoidChance() - chance * 1.5) < 1e-9)
		assert.is_true(attributes:getSpeed() > speed)
		assert.is_true(attributes:getRecoveryScale() > 1)
	end)
end)
