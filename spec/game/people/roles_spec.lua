local Roles = require("game.people.roles")
local testHeroes = require("spec.heroes")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")

local BASIC = { "basic_strike", "guard", "first_aid", "taunt", "basic_sneak" }

---@param ... AbilityId The abilities beyond the basic ones
---@return AbilityId[]
local function with(...)
	local ids = { unpack(BASIC) }
	for _, id in ipairs({ ... }) do
		table.insert(ids, id)
	end
	return ids
end

---@param stats table<StatName, integer>?
---@param ids AbilityId[]
---@return RoleId
local function roleOf(stats, ids)
	return testHeroes.profile(stats, ids).role
end

describe("Roles", function()
	it("suggests DPS where nothing stands out", function()
		assert.are.equal("dps", roleOf(nil, with()))
	end)

	it("goes by stats and by abilities beyond the basic ones", function()
		assert.are.equal("tank", roleOf({ constitution = 13 }, with()))
		assert.are.equal("tank", roleOf(nil, with("iron_guard")))
		assert.are.equal("healer", roleOf(nil, with("bandage")))
		assert.are.equal("dps", roleOf({ strength = 14, dexterity = 14 }, with("bandage")))
	end)

	it("suggests a scout only with a better sneak than the basic one, which starts with sneak on", function()
		assert.are.equal("dps", roleOf({ dexterity = 16 }, with()))
		assert.are.equal("scout", roleOf({ dexterity = 16 }, with("shadow_walk")))
		assert.are.equal(1, testHeroes.profile({ dexterity = 16 }, with("shadow_walk")).priorities.sneak)
		assert.is_nil(testHeroes.profile(nil, with()).priorities.sneak)
	end)

	it("never suggests a healer with only first aid", function()
		assert.are.equal("dps", roleOf({ wisdom = 18, charisma = 18 }, with()))
		assert.are.equal("dps", Roles.suggest(testHeroes.profile().person.stats, BASIC).id)
	end)

	it("starts a tank taunting and guarding between attacks", function()
		local tactics = Unit.new(Vec2.new(1, 1), testHeroes.profile(nil, with("iron_guard"))):getTactics()

		assert.are.same({ "revive", "support", "heal", "save", "attack", "block", "explore" }, tactics:getActions(true))
		assert.is_true(tactics:takesTurns())
	end)

	it("starts a healer with its cheapest attack, and others with their strongest", function()
		---@param ids AbilityId[]
		---@return AbilityId
		local function attackOf(ids)
			local stats = { wisdom = 14, charisma = 14 }
			return Unit.new(Vec2.new(1, 1), testHeroes.profile(stats, ids)):getLoadout():getActive("attack").id
		end

		assert.are.equal("basic_strike", attackOf(with("bandage", "punch")))
		assert.are.equal("punch", attackOf(with("punch")))
	end)
end)
