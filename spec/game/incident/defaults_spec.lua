local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local Squad = require("game.squad")
local testHeroes = require("spec.heroes")
local UnitSetup = require("game.incident.unit_setup")

testHeroes.plainVillains()

--- Stats and abilities that suggest each role
---@type table<RoleId, { stats: table<StatName, integer>?, abilities: AbilityId[] }>
local ROLES = {
	dps = { abilities = { "basic_strike", "punch", "guard", "first_aid" } },
	tank = { stats = { constitution = 16 }, abilities = { "basic_strike", "guard", "first_aid", "taunt" } },
	healer = { abilities = { "basic_strike", "guard", "first_aid", "field_medicine" } },
	scout = { stats = { dexterity = 16 }, abilities = { "basic_strike", "guard", "first_aid", "shadow_walk" } },
}

--- A hero of a role beside a downed friend, with a villain who does nothing, seen or behind a wall
---@param role RoleId
---@param seen boolean
---@return Incident incident
---@return Unit hero
---@return Unit friend
local function newIncident(role, seen)
	local rows = seen and { "@@.....v", "........" } or { "@@..#..v", "....#..." }
	local squad = Squad.new({
		testHeroes.profile(ROLES[role].stats, ROLES[role].abilities),
		testHeroes.profile(),
	})
	local incident = Incident.new(Layout.new(rows), squad, "combat", nil, testHeroes.noLuck)
	local hero, friend = incident:getHeroes()[1], incident:getHeroes()[2]
	assert.are.equal(role, hero:getAttributes():getCharacter().role)
	local villain = incident:getVillains()[1]
	villain:getTactics():setAll({})
	villain:getPatrol():finish(villain)
	villain.update = function() end
	friend:takeDamage(friend:getMaxHealth())
	return incident, hero, friend
end

describe("Usual priorities with a friend down", function()
	it("sends only healers and scouts to them with an enemy in sight", function()
		for role, goes in pairs({ dps = false, tank = false, healer = true, scout = true }) do
			local incident, hero = newIncident(role, true)

			incident:update(0.05)

			assert.are.equal(goes, hero:getDoing() == "revive", role)
		end
	end)

	it("keeps a fighter fighting whose attack is cooling down, or who has no Stamina", function()
		for _, role in ipairs({ "dps", "tank" }) do
			local incident, hero = newIncident(role, true)
			local energy = hero:getEnergy()
			energy:use(assert(energy:getReady("attack")))
			incident:update(0.05)
			assert.are_not.equal("revive", hero:getDoing(), role)

			local stamina = energy:getPool("stamina")
			stamina:spend(stamina:get())
			incident:update(0.05)

			assert.are.equal("attack", hero:getDoing(), role)
		end
	end)

	it("sends anyone to them with no enemy in sight", function()
		for role in pairs(ROLES) do
			local incident, hero = newIncident(role, false)

			incident:update(0.05)

			assert.are.equal("revive", hero:getDoing(), role)
		end
	end)
end)

describe("A hero saved with the former usual priorities", function()
	---@param role RoleId
	---@param priorities ActionPriorities
	---@param revised boolean?
	---@return ActionPriorities
	local function loaded(role, priorities, revised)
		local _, hero = newIncident(role, false)
		UnitSetup.apply(hero, { priorities = priorities, explores = true, heal = "first_aid", revised = revised })
		return hero:getTactics():getAll()
	end

	it("gets the present ones", function()
		assert.are.same(
			{ revive = 3, heal = 3, attack = 2, save = 1, explore = 4 },
			loaded("dps", { revive = 1, heal = 2, attack = 3, save = 2, sneak = 1, explore = 4 })
		)
		assert.are.same(
			{ support = 1, save = 1, block = 2, attack = 2, revive = 3, heal = 3, explore = 4 },
			loaded("tank", { revive = 1, heal = 2, support = 1, block = 3, attack = 3, save = 2, explore = 4 })
		)
	end)

	it("keeps a buff level with attacking", function()
		local priorities = loaded("dps", { revive = 1, heal = 2, support = 3, attack = 3, save = 2 })

		assert.are.equal(2, priorities.support)
	end)

	it("keeps any the player changed", function()
		local changed = { revive = 1, heal = 2, attack = 4, save = 2 }

		assert.are.same(changed, loaded("dps", changed))
	end)

	it("gets them only once", function()
		local former = { revive = 1, heal = 2, attack = 3, save = 2 }

		assert.are.same(former, loaded("dps", former, true))
	end)
end)
