local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local testHeroes = require("spec.heroes")
local Squad = require("game.squad")
local Log = require("core.log")
local Vec2 = require("core.math.vec2")
local UnitSetup = require("game.incident.unit_setup")

testHeroes.plainVillains()

--- An incident with a fresh squad filling every hero starting tile
---@param rows string[]
---@return Incident
local function newIncident(rows)
	local layout = Layout.new(rows)
	local incident = Incident.new(layout, testHeroes.squad(#layout:getStarts()), "combat", nil, testHeroes.noLuck)
	testHeroes.set(incident:getHeroes(), "fight")
	return incident
end

describe("Incident", function()
	local incident, first, second

	before_each(function()
		incident = newIncident({ "@.....", "......", "@....#" })
		first, second = incident:getHeroes()[1], incident:getHeroes()[2]
	end)

	it("finds the middle of the selected heroes", function()
		assert.are.same(Vec2.new(1, 1), incident:getSelectedCentre())

		incident:toggleSelected(second)
		assert.are.same(Vec2.new(1, 2), incident:getSelectedCentre())

		incident:clearSelection()
		assert.is_nil(incident:getSelectedCentre())
	end)

	it("moves only the selected hero, a few tiles each second", function()
		incident:select(second)
		assert.is_true(incident:orderMove(Vec2.new(5, 3)))

		incident:update(0.5)

		assert.are.same(Vec2.new(3.5, 3), second:getPosition())
		assert.are.same(Vec2.new(1, 1), first:getPosition())

		incident:update(10)

		assert.are.same(Vec2.new(5, 3), second:getPosition())
	end)

	it("stands still while paused, but takes orders", function()
		incident:getClock():togglePause()
		assert.is_true(incident:orderMove(Vec2.new(6, 1)))

		incident:update(1)

		assert.are.same(Vec2.new(1, 1), first:getPosition())
	end)

	it("moves at a quarter speed while slowed", function()
		incident:getClock():toggleSlow()
		incident:orderMove(Vec2.new(6, 1))

		incident:update(0.4)

		assert.are.same(Vec2.new(1.5, 1), first:getPosition())
	end)

	it("finishes the step under way before taking a new route", function()
		incident:orderMove(Vec2.new(6, 1))
		incident:update(0.1)

		incident:orderMove(Vec2.new(1, 1))

		assert.are.same({ Vec2.new(2, 1), Vec2.new(1, 1) }, first:getPath())
	end)

	it("refuses walls and tiles another hero is bound for", function()
		assert.is_false(incident:orderMove(Vec2.new(6, 3)))
		assert.is_false(incident:orderMove(Vec2.new(1, 3)))
		assert.are.same({}, first:getPath())
	end)

	it("finds the hero under a point", function()
		assert.are.equal(second, incident:heroAt(1.4, 2.6))
		assert.is_nil(incident:heroAt(3, 2))
	end)
end)

describe("Incident combat", function()
	---@param incident Incident
	---@param seconds number
	local function run(incident, seconds)
		for _ = 1, seconds * 20 do
			incident:update(0.05)
		end
	end

	it("reports what units do to each other, once", function()
		local incident = newIncident({ "@v" })

		incident:update(0.05)

		local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		local events = incident:takeCombatEvents()
		assert.are.same({ kind = "hit", by = hero, target = villain, ability = "Punch", amount = 15 }, events[1])
		assert.are.equal("Basic strike", events[2].ability)
		assert.are.same({}, incident:takeCombatEvents())
	end)

	it("has units close in and fight until one side is down", function()
		local incident = newIncident({ "@...v" })
		assert.is_nil(incident:getOutcome())

		run(incident, 10)

		assert.are.equal("won", incident:getOutcome())
		assert.is_true(incident:getHeroes()[1]:getHealth() < 100)
	end)

	it("does nothing more once decided, so nobody is healed", function()
		local incident = newIncident({ "@@.........v" })
		local healer, friend = incident:getHeroes()[1], incident:getHeroes()[2]
		local villain = incident:getVillains()[1]
		friend:takeDamage(50)
		testHeroes.set({ healer }, "healer")
		villain:takeDamage(villain:getMaxHealth())

		run(incident, 2)

		assert.are.equal("won", incident:getOutcome())
		assert.are.equal(50, friend:getHealth())
		assert.are.same({}, incident:takeCombatEvents())
	end)

	it("is lost once every hero is down", function()
		local incident = newIncident({ "vvv", "v@v", "vvv" })

		run(incident, 20)

		assert.are.equal("lost", incident:getOutcome())
		assert.is_nil(incident:heroAt(2, 2))
	end)

	it("leaves alone an enemy it cannot see, however short the walk", function()
		local incident = newIncident({ "@#v", ".#.", "..." })

		run(incident, 1)

		assert.are.same(Vec2.new(1, 1), incident:getHeroes()[1]:getPosition())
	end)

	it("does not let an attack cut past a wall corner", function()
		local incident = newIncident({ "@#", ".v" })

		incident:update(0.01)

		assert.are.equal(50, incident:getVillains()[1]:getHealth())
	end)

	it("does no harm while paused", function()
		local incident = newIncident({ "@v" })
		incident:getClock():togglePause()

		run(incident, 2)

		assert.are.equal(100, incident:getHeroes()[1]:getHealth())
		assert.are.equal(50, incident:getVillains()[1]:getHealth())
	end)

	it("sends a hero after the ordered villain rather than the nearest", function()
		local incident = newIncident({ "v@.........v" })
		local near, far = incident:getVillains()[1], incident:getVillains()[2]
		incident:orderAttack(far)

		run(incident, 1)

		-- Hit once in passing, but not stayed for
		assert.are.equal(35, near:getHealth())
		assert.is_true(incident:getHeroes()[1]:getPosition():xy() > 5)
	end)

	it("fights whoever it passes under a move order, without stopping", function()
		local incident = newIncident({ "v@....." })
		incident:orderMove(Vec2.new(7, 1))

		incident:update(0.5)

		assert.are.equal(35, incident:getVillains()[1]:getHealth())
		assert.are.same(Vec2.new(4.5, 1), incident:getHeroes()[1]:getPosition())
	end)

	it("heals whoever it passes under a move order, without stopping", function()
		local incident = newIncident({ "@@.....", ".......", "......v" })
		local healer, friend = incident:getHeroes()[1], incident:getHeroes()[2]
		testHeroes.set({ healer }, "healer")
		friend:takeDamage(50)
		incident:select(healer)
		incident:orderMove(Vec2.new(1, 3))

		incident:update(0.1)

		assert.is_true(friend:getHealth() > 50)
		assert.is_true(select(2, healer:getPosition():xy()) > 1)
	end)

	it("blocks under a move order", function()
		local incident = newIncident({ "v@....." })
		local hero = incident:getHeroes()[1]
		incident:setActionPriority(hero, "block", 1)
		incident:orderMove(Vec2.new(7, 1))

		incident:update(0.05)

		assert.is_not_nil(hero:getBlock())
		assert.are.equal(50, incident:getVillains()[1]:getHealth())
	end)

	it("keeps attackers on tiles of their own", function()
		local incident = newIncident({ "@..", "...", "v.v" })
		run(incident, 3)

		local first, second = incident:getVillains()[1], incident:getVillains()[2]
		assert.are_not.same(first:getPosition(), second:getPosition())
	end)
end)

describe("Incident group orders", function()
	local incident, first, second

	before_each(function()
		incident = newIncident({ "@.....", "@.....", "......" })
		first, second = incident:getHeroes()[1], incident:getHeroes()[2]
	end)

	it("selects the heroes inside a box dragged either way", function()
		incident:selectWithin(2, 3, 0, 0)

		assert.are.same({ first, second }, incident:getSelected())
	end)

	it("keeps the selection when the box is empty", function()
		incident:selectWithin(3, 1, 5, 3)

		assert.are.same({ first }, incident:getSelected())
	end)

	it("adds and removes single heroes", function()
		incident:toggleSelected(second)
		assert.are.same({ first, second }, incident:getSelected())

		incident:toggleSelected(first)
		assert.are.same({ second }, incident:getSelected())
	end)

	it("stays with nothing selected once cleared", function()
		incident:clearSelection()
		incident:update(0.1)

		assert.are.same({}, incident:getSelected())
		assert.is_false(incident:orderMove(Vec2.new(5, 1)))
	end)

	it("moves the selection on when the only selected hero goes down", function()
		first:takeDamage(200)
		incident:update(0.1)

		assert.are.same({ second }, incident:getSelected())
	end)

	it("sends the selected heroes to neighbouring tiles of their own", function()
		incident:selectWithin(0, 0, 2, 3)

		assert.is_true(incident:orderMove(Vec2.new(5, 1)))

		assert.are.same(Vec2.new(5, 1), first:getDestination())
		assert.are.same(Vec2.new(4, 1), second:getDestination())
	end)

	it("selects every hero still up, or none when all are selected", function()
		incident:toggleSelectAll()
		assert.are.equal(#incident:getHeroes(), #incident:getSelected())

		incident:toggleSelectAll()
		assert.are.equal(0, #incident:getSelected())
	end)

	it("sets every selected hero on the same villain", function()
		incident = newIncident({ "@....v", "@....." })
		incident:selectWithin(0, 0, 2, 3)
		local villain = incident:getVillains()[1]

		incident:orderAttack(villain)

		for _, hero in ipairs(incident:getHeroes()) do
			assert.are.equal(villain, hero:getOrderedTarget())
		end
	end)
end)

describe("Incident squad health", function()
	local layout = Layout.new({ "@...v", "@....", "....." })

	it("starts each hero with the health the squad carries, leaving the downed down", function()
		local squad = testHeroes.squad(2)
		squad:getMembers()[1].health = 0
		squad:getMembers()[2].health = 40

		local incident = Incident.new(layout, squad, "combat", nil, testHeroes.noLuck)
		local first, second = incident:getHeroes()[1], incident:getHeroes()[2]

		assert.is_false(first:isAlive())
		assert.are.equal(40, second:getHealth())
		assert.are.same({ second }, incident:getSelected())
	end)

	it("stores the heroes' health in the squad", function()
		local squad = testHeroes.squad(2)
		local incident = Incident.new(layout, squad, "combat", nil, testHeroes.noLuck)
		incident:getHeroes()[1]:takeDamage(30)
		incident:getHeroes()[2]:takeDamage(200)

		incident:storeHeroes()

		assert.are.equal(70, squad:getMembers()[1].health)
		assert.are.equal(0, squad:getMembers()[2].health)
	end)
end)

describe("Incident set up", function()
	it("starts each hero as they were last left, in the next incident", function()
		local squad = Squad.new({ testHeroes.profile(), testHeroes.profile() })
		local layout = Layout.new({ "@@..........v" })
		local incident = Incident.new(layout, squad, "combat", nil, testHeroes.noLuck)
		local healer = incident:getHeroes()[1]
		incident:setActionPriority(healer, "attack", nil)
		incident:setActionPriority(healer, "block", 4)
		incident:chooseAbility(healer, "basic_strike")
		incident:chooseAbility(healer, "first_aid")
		incident:storeHeroes()

		local after = Incident.new(layout, squad, "combat", nil, testHeroes.noLuck):getHeroes()

		local changed = { revive = 3, heal = 3, block = 4, save = 1, explore = 4 }
		assert.are.same(
			{ priorities = changed, explores = true, revised = true, reaction = "fight", attack = "basic_strike", block = "guard", heal = "first_aid" },
			UnitSetup.of(after[1])
		)
		local usual = { revive = 3, heal = 3, attack = 2, save = 1, explore = 4 }
		assert.are.same(
			{ priorities = usual, explores = true, revised = true, reaction = "fight", attack = "punch", block = "guard", heal = "field_medicine" },
			UnitSetup.of(after[2])
		)
	end)

	it("keeps the chosen attack of a hero saved before there were priorities for each action", function()
		local hero = newIncident({ "@" }):getHeroes()[1]

		UnitSetup.apply(hero, { priority = "support", fight = "guard", attack = "basic_strike" })

		assert.are.equal("basic_strike", UnitSetup.of(hero).attack)
		assert.are.same({ attack = 3 }, UnitSetup.of(hero).priorities)
	end)
end)

describe("Incident priorities", function()
	---@param incident Incident
	---@param seconds number
	local function run(incident, seconds)
		for _ = 1, seconds * 20 do
			incident:update(0.05)
		end
	end

	--- An incident with one hero who has these abilities as well as the basic ones
	---@param rows string[]
	---@param extra AbilityId[]
	---@return Incident
	local function withAbilities(rows, extra)
		---@type AbilityId[]
		local abilities = { "basic_strike", "guard", "first_aid", unpack(extra) }
		local squad = Squad.new({ testHeroes.profile(nil, abilities) })
		local incident = Incident.new(Layout.new(rows), squad, "combat", nil, testHeroes.noLuck)
		testHeroes.set(incident:getHeroes(), "fight")
		return incident
	end

	it("changes the priority of the hero it is given, selected or not", function()
		local incident = newIncident({ "@....", "@...." })
		local first, second = incident:getHeroes()[1], incident:getHeroes()[2]

		incident:setActionPriority(second, "heal", 2)

		assert.are.equal(2, second:getTactics():get("heal"))
		assert.is_nil(first:getTactics():get("heal"))
	end)

	it("changes the ability of the hero it is given, selected or not", function()
		local incident = newIncident({ "@....", "@...." })
		local first, second = incident:getHeroes()[1], incident:getHeroes()[2]

		incident:chooseAbility(second, "guard")
		assert.are.equal("guard", second:getLoadout():getActive("block").id)
		assert.are.equal("punch", first:getLoadout():getActive("attack").id)
	end)

	it("has a hero with only block stand their ground and deal no damage", function()
		local incident = newIncident({ "@...v" })
		local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		hero:getTactics():setAll({ block = 1 })

		run(incident, 3)

		assert.are.equal(50, villain:getHealth())
		assert.are.same(Vec2.new(1, 1), hero:getPosition())
		assert.is_true(hero:isGuarding())
	end)

	--- A hero next to a villain, after some seconds in which hits land only on the unguarded
	---@param priorities ActionPriorities
	---@param seconds number
	---@return Unit hero
	---@return Unit villain
	---@return CombatEvent[] events
	local function duel(priorities, seconds)
		local incident = Incident.new(Layout.new({ "@v" }), testHeroes.squad(1), "combat", nil, function()
			return 0.2
		end)
		local hero = incident:getHeroes()[1]
		hero:getTactics():setAll(priorities)
		run(incident, seconds)
		return hero, incident:getVillains()[1], incident:takeCombatEvents()
	end

	it("lets a guarding hero avoid hits that would otherwise land", function()
		assert.are.equal(100, duel({ block = 1 }, 0.7):getHealth())
		assert.is_true(duel({ attack = 1 }, 0.7):getHealth() < 100)
	end)

	it("gets no help from a guard that is still cooling down from the last hit", function()
		local once = 100 - testHeroes.villain("dps").abilities[1].strength
		assert.are.equal(once, duel({ block = 1 }, 1.2):getHealth())
		assert.are.equal(once, duel({ block = 1 }, 1.4):getHealth())
	end)

	it("attacks at full rate and guards in between with block and attack level", function()
		local hero, villain = duel({ block = 3, attack = 3 }, 0.7)
		local _, attacked = duel({ attack = 3 }, 0.7)

		assert.are.equal(100, hero:getHealth())
		assert.are.equal(attacked:getHealth(), villain:getHealth())
		assert.is_true(villain:getHealth() < 50)
	end)

	it("blocks rather than attacks with block ranked higher, until it can't pay for it", function()
		local _, villain = duel({ block = 2, attack = 3 }, 2)
		assert.are.equal(50, villain:getHealth())

		local incident = newIncident({ "@v" })
		local hero = incident:getHeroes()[1]
		hero:getTactics():setAll({ block = 2, attack = 3 })
		hero:getEnergy():getPool("stamina"):set(0)
		incident:update(0.05)
		assert.are.equal("attack", hero:getDoing())
	end)

	it("takes a block on the move without striking", function()
		local incident = newIncident({ "v@....." })
		incident:getHeroes()[1]:getTactics():setAll({ block = 1 })
		incident:orderMove(Vec2.new(7, 1))

		incident:update(0.05)

		assert.are.equal(50, incident:getVillains()[1]:getHealth())
	end)

	it("never blocks with attack ranked higher", function()
		local _, _, events = duel({ block = 3, attack = 2 }, 2)

		for _, event in ipairs(events) do
			assert.are_not.equal("blocked", event.kind)
		end
	end)

	it("attacks on an order, whatever the priorities, and keeps them", function()
		local incident = newIncident({ "@...v" })
		local hero = incident:getHeroes()[1]
		hero:getTactics():setAll({ heal = 1 })

		incident:orderAttack(incident:getVillains()[1])
		run(incident, 2)

		assert.is_true(incident:getVillains()[1]:getHealth() < 50)
		assert.are.same({ heal = 1 }, hero:getTactics():getAll())
	end)

	it("drops an attack order when the priorities change", function()
		local incident = newIncident({ "@...v" })
		local hero = incident:getHeroes()[1]
		incident:orderAttack(incident:getVillains()[1])

		incident:setActionPriority(hero, "attack", 2)

		assert.is_nil(hero:getOrderedTarget())
	end)

	it("leaves a friend who is only scratched, and sees one who is hurt through to full health", function()
		local incident = newIncident({ "@@" })
		local healer, friend = incident:getHeroes()[1], incident:getHeroes()[2]
		testHeroes.set({ healer }, "healer")

		friend:takeDamage(20)
		run(incident, 1)
		assert.are.equal(80, friend:getHealth())

		friend:takeDamage(20)
		run(incident, 6)
		assert.are.equal(100, friend:getHealth())
	end)

	it("keeps the priority through a move order", function()
		local incident = newIncident({ "@...." })
		testHeroes.set(incident:getHeroes(), "healer")

		incident:orderMove(Vec2.new(4, 1))
		run(incident, 2)

		assert.are.same({ revive = 1, heal = 2 }, incident:getHeroes()[1]:getTactics():getAll())
		assert.are.same(Vec2.new(4, 1), incident:getHeroes()[1]:getPosition())
	end)

	it("walks up to a damaged friend and restores their health", function()
		local incident = newIncident({ "@...@" })
		local healer, friend = incident:getHeroes()[1], incident:getHeroes()[2]
		friend:takeDamage(50)
		testHeroes.set({ healer }, "healer")

		run(incident, 2)

		assert.are.same(Vec2.new(4, 1), healer:getPosition())
		assert.is_true(friend:getHealth() > 58 and friend:getHealth() < 66)
	end)

	it("heals themselves, no further than full health", function()
		local incident = newIncident({ "@...." })
		local hero = incident:getHeroes()[1]
		hero:takeDamage(40)
		testHeroes.set({ hero }, "healer")

		run(incident, 6)

		assert.are.equal(100, hero:getHealth())
	end)

	it("gets a downed hero up after a few seconds, before healing them", function()
		local incident = newIncident({ "@@..." })
		local friend = incident:getHeroes()[2]
		friend:takeDamage(200)
		testHeroes.set({ incident:getHeroes()[1] }, "healer")

		run(incident, 2)
		assert.are.equal(0, friend:getHealth())
		assert.is_true(friend:getReviveProgress() > 0.5)
		incident:takeCombatEvents()

		run(incident, 1.5)

		assert.are.equal("revive", incident:takeCombatEvents()[1].kind)
		run(incident, 2)
		assert.is_true(friend:getHealth() > 1)
	end)

	it("lets others walk over and stand on a downed hero, who steps aside on getting up", function()
		local incident = newIncident({ "@@..." })
		local hero, friend = incident:getHeroes()[1], incident:getHeroes()[2]
		friend:takeDamage(200)
		testHeroes.set({ hero }, "healer")
		testHeroes.set({ friend }, "fight")

		assert.is_true(incident:orderMove(Vec2.new(2, 1)))
		run(incident, 6)

		assert.is_true(friend:isAlive())
		assert.are_not.equal(hero:getDestination(), friend:getDestination())
	end)

	it("gets at an enemy past downed heroes filling the only way through", function()
		local layout = Layout.new({ "@@@v" })
		local incident = Incident.new(layout, testHeroes.squad(3), "combat", nil, testHeroes.noLuck)
		local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		incident:getHeroes()[2]:takeDamage(200)
		incident:getHeroes()[3]:takeDamage(200)
		testHeroes.set({ hero }, "fight")
		villain:getTactics():setAll({})
		villain:getPatrol():finish(villain)

		run(incident, 5)

		assert.is_true(villain:getHealth() < villain:getMaxHealth())
	end)

	it("only gets a downed hero up with basic first aid", function()
		local layout = Layout.new({ "@@..." })
		local squad = Squad.new({ testHeroes.profile(nil, { "basic_strike", "first_aid" }), testHeroes.profile() })
		local incident = Incident.new(layout, squad, "combat", nil, testHeroes.noLuck)
		local friend = incident:getHeroes()[2]
		friend:takeDamage(200)
		testHeroes.set({ incident:getHeroes()[1] }, "healer")
		testHeroes.set({ friend }, "fight")

		run(incident, 10)

		assert.are.equal(1, friend:getHealth())
	end)

	it("has no means to heal without a support ability", function()
		local squad = Squad.new({ testHeroes.profile(nil, { "basic_strike" }) })
		local incident = Incident.new(Layout.new({ "@...." }), squad, "combat", nil, testHeroes.noLuck)
		local tactics = incident:getHeroes()[1]:getTactics()

		assert.is_false(tactics:isOpen("heal"))
		assert.is_false(tactics:lists("heal"))
		assert.is_true(tactics:isOpen("save"))
	end)

	it("stays with one patient rather than going back and forth", function()
		local incident = newIncident({ "@@.....@" })
		local heroes = incident:getHeroes()
		heroes[1]:takeDamage(40)
		heroes[3]:takeDamage(40)
		testHeroes.set({ heroes[2] }, "healer")

		run(incident, 1)

		assert.are.same(Vec2.new(2, 1), heroes[2]:getPosition())
		assert.is_true(heroes[1]:getHealth() > 67)
	end)

	it("follows a friend who is not supporting when nobody needs help", function()
		local incident = newIncident({ "@@.....@" })
		local heroes = incident:getHeroes()
		testHeroes.set({ heroes[1], heroes[2] }, "healer")

		run(incident, 2)

		-- One of them is next to the friend and the other behind, whichever got there first
		local tiles = { heroes[1]:getDestination(), heroes[2]:getDestination() }
		table.sort(tiles, function(a, b)
			return (a:xy()) < (b:xy())
		end)
		assert.are.same({ Vec2.new(6, 1), Vec2.new(7, 1) }, tiles)
	end)

	it("saves civilians by itself when saving is on", function()
		local incident = Incident.new(Layout.new({ "@.c..c" }), testHeroes.squad(1), "rescue", 60, testHeroes.noLuck)

		run(incident, 12)

		assert.are.equal("won", incident:getOutcome())
		assert.are.same({ 2, 2 }, { incident:getRescueResult() })
	end)

	it("shares civilians out between heroes saving them", function()
		local incident = Incident.new(Layout.new({ "@.c.....c.@" }), testHeroes.squad(2), "rescue", 60, testHeroes.noLuck)

		run(incident, 6)

		assert.are.equal("won", incident:getOutcome())
	end)

	it("fights with saving on and nobody to save", function()
		local incident = withAbilities({ "@v" }, {})
		testHeroes.set(incident:getHeroes(), "objective")

		run(incident, 1)

		assert.is_true(incident:getVillains()[1]:getHealth() < 50)
	end)

	it("lets go of a civilian it chose to revive a friend, but not of one it was sent to", function()
		---@param ordered boolean
		---@return number progress
		local function progressAfterFriendFalls(ordered)
			local incident = Incident.new(Layout.new({ "@c.@" }), testHeroes.squad(2), "rescue", 60, testHeroes.noLuck)
			local saver, friend = incident:getHeroes()[1], incident:getHeroes()[2]
			testHeroes.set({ friend }, "fight")
			-- Set so that reviving comes first
			saver:getTactics():setAll({ revive = 1, save = 2 })
			local civilian = incident:getCivilians()[1]
			if ordered then
				incident:orderSave(civilian)
			end
			run(incident, 1)
			friend:takeDamage(200)
			run(incident, 1)
			assert.are.equal(ordered and "save" or "revive", saver:getDoing())
			return civilian:getProgress()
		end

		assert.are.equal(0, progressAfterFriendFalls(false))
		assert.is_true(progressAfterFriendFalls(true) > 0.4)
	end)
end)

describe("Incident rescue", function()
	local incident, hero, civilian

	---@param seconds number
	local function run(seconds)
		for _ = 1, seconds * 10 do
			incident:update(0.1)
		end
	end

	---@param rows string[]
	local function start(rows)
		local layout = Layout.new(rows)
		incident = Incident.new(layout, testHeroes.squad(#layout:getStarts()), "rescue", 60, testHeroes.noLuck)
		testHeroes.set(incident:getHeroes(), "fight")
		hero = incident:getHeroes()[1]
		civilian = incident:getCivilians()[1]
	end

	before_each(function()
		start({ "@..c.c" })
	end)

	it("has civilians and a time limit only in a rescue", function()
		local other = Incident.new(Layout.new({ "@.cv" }), testHeroes.squad(1), "combat", nil, testHeroes.noLuck)

		assert.are.same({}, other:getCivilians())
		assert.is_nil(other:getTimeLeft())
		assert.are.equal(2, #incident:getCivilians())
	end)

	it("sends a hero next to a civilian to save them", function()
		assert.are.equal(civilian, incident:civilianAt(4.2, 1))
		incident:orderSave(civilian)

		run(3)

		assert.are.same(Vec2.new(3, 1), hero:getPosition())
		assert.is_false(civilian:isSaved())
		assert.is_true(civilian:getProgress() > 0)

		run(2)

		assert.is_true(civilian:isSaved())
		assert.is_nil(incident:civilianAt(4, 1))
		assert.is_nil(hero:getRescue())
	end)

	it("resets the save on another order, but not on asking again", function()
		incident:orderSave(civilian)
		run(2)
		local progress = civilian:getProgress()

		incident:orderSave(civilian)
		assert.are.equal(progress, civilian:getProgress())

		incident:orderMove(Vec2.new(1, 1))
		assert.are.equal(0, civilian:getProgress())
	end)

	it("lets only one hero's save count", function()
		start({ "@c@" })
		incident:selectWithin(1, 1, 3, 1)
		incident:orderSave(civilian)

		run(2)

		assert.is_false(civilian:isSaved())
	end)

	it("keeps the save going through damage, but not once the hero is down", function()
		incident:orderSave(civilian)
		run(2)
		local progress = civilian:getProgress()

		hero:takeDamage(1)
		assert.are.equal(progress, civilian:getProgress())

		hero:takeDamage(hero:getMaxHealth())
		assert.are.equal(0, civilian:getProgress())
	end)

	it("does not let a move order end on a civilian", function()
		assert.is_false(incident:orderMove(Vec2.new(4, 1)))
	end)

	it("is won when time runs out with half saved", function()
		incident:orderSave(civilian)
		run(10)
		assert.is_nil(incident:getOutcome())

		incident:update(100)

		assert.are.equal("won", incident:getOutcome())
	end)

	it("is lost when time runs out with nobody saved, and nothing happens after", function()
		incident:update(100)
		incident:orderSave(civilian)
		run(10)

		assert.are.equal("lost", incident:getOutcome())
		assert.is_false(civilian:isSaved())
		assert.are.same(Vec2.new(1, 1), hero:getPosition())
	end)

	it("rates a decided rescue by the share saved", function()
		incident:orderSave(civilian)
		run(10)
		assert.is_nil(incident:getRescueResult())

		incident:update(100)

		assert.are.same({ 1, 2 }, { incident:getRescueResult() })
	end)

	it("gives no result once the squad is down", function()
		hero:takeDamage(hero:getMaxHealth())

		assert.is_nil(incident:getRescueResult())
	end)

	it("reports who was saved and how the rescue finished", function()
		incident:orderSave(civilian)
		run(10)
		incident:update(100)

		assert.are.same({
			{ type = "civilian_saved" },
			{ type = "rescue_finished", saved = 1, total = 2 },
		}, incident:getEvents())
	end)

	it("is won as soon as everyone is saved, with villains still up", function()
		start({ "@c.#v" })
		incident:orderSave(civilian)

		run(5)

		assert.are.equal("won", incident:getOutcome())
	end)
end)

describe("Incident boss", function()
	local layout = Layout.new({ "@......B", "v.v.v.v." })

	it("has the boss as well as every ordinary villain", function()
		local incident = Incident.new(layout, testHeroes.squad(1), "boss", nil, testHeroes.noLuck)
		local boss = assert(incident:getBoss())

		assert.are.equal(5, #incident:getVillains())
		assert.are.same(Vec2.new(8, 1), boss:getPosition())
		assert.is_true(boss:getMaxHealth() > incident:getVillains()[1]:getMaxHealth())
	end)

	it("leaves the boss out of other incidents", function()
		local incident = Incident.new(layout, testHeroes.squad(1), "combat", nil, testHeroes.noLuck)

		assert.is_nil(incident:getBoss())
		assert.are.equal(4, #incident:getVillains())
	end)

	it("reports each villain defeated", function()
		local incident = Incident.new(layout, testHeroes.squad(1), "boss", nil, testHeroes.noLuck)
		local boss = assert(incident:getBoss())
		boss:takeDamage(boss:getMaxHealth())

		assert.are.same({ { type = "villain_defeated" } }, incident:getEvents())
	end)
end)

describe("Incident logging", function()
	before_each(Log.reset)

	---@param message string
	---@return LogEntry[]
	local function logged(message)
		local found = {}
		for _, entry in ipairs(Log.getEntries()) do
			if entry.message == message then
				table.insert(found, entry)
			end
		end
		return found
	end

	it("logs a unit going down and the outcome once each", function()
		local incident = newIncident({ "@v" })

		for _ = 1, 100 do
			incident:update(1)
		end

		assert.are.equal(1, #logged("Unit down"))
		assert.are.equal(1, #logged("Incident decided"))
	end)
end)

describe("Incident sight", function()
	--- A wall with a way round it at the bottom, a villain and a civilian behind it
	local ROWS = { "@..#.v", "...#.c", "...#..", "......" }

	---@param rows string[]
	---@param stopType MissionStopType?
	---@return Incident
	local function started(rows, stopType)
		local layout = Layout.new(rows)
		local incident = Incident.new(layout, testHeroes.squad(#layout:getStarts()), stopType or "combat", 60, testHeroes.noLuck)
		testHeroes.set(incident:getHeroes(), "fight")
		return incident
	end

	---@param incident Incident
	---@param seconds number
	local function run(incident, seconds)
		for _ = 1, seconds * 20 do
			incident:update(0.05)
		end
	end

	it("neither shows nor lets be picked out what is behind a wall", function()
		local incident = started(ROWS, "rescue")
		local villain = incident:getVillains()[1]

		assert.is_false(incident:isShown(villain))
		assert.is_nil(incident:villainAt(6, 1))
		assert.is_nil(incident:civilianAt(6, 2))
		assert.is_false(incident:getVisibility():isDiscovered(6, 1))
	end)

	it("shows the walls beside the floor it has seen", function()
		local incident = started(ROWS)

		assert.is_true(incident:getVisibility():isDiscovered(4, 1))
		assert.is_true(incident:getVisibility():isInSight(4, 1))
	end)

	it("keeps tiles and civilians shown once out of sight", function()
		local rows = { "@....#c..v", ".....#....", ".....#....", ".........." }
		local incident = started(rows, "rescue")
		testHeroes.set(incident:getHeroes(), "healer")

		assert.is_false(incident:getVisibility():isDiscovered(7, 1))
		assert.is_true(incident:orderMove(Vec2.new(5, 4)))
		run(incident, 2)
		assert.is_true(incident:orderMove(Vec2.new(7, 4)))
		run(incident, 1)
		assert.is_true(incident:getVisibility():isInSight(7, 1))

		assert.is_true(incident:orderMove(Vec2.new(1, 1)))
		run(incident, 4)

		assert.is_true(incident:getVisibility():isDiscovered(7, 1))
		assert.is_false(incident:getVisibility():isInSight(7, 1))
		assert.is_not_nil(incident:civilianAt(7, 1))
	end)

	it("refuses a move to a tile that has not been discovered, floor or not", function()
		local incident = started(ROWS)

		assert.is_false(incident:orderMove(Vec2.new(6, 1)))
		assert.are.same({}, incident:getHeroes()[1]:getPath())
	end)

	it("lets a villain act on a hero it sees from the start, and not on one it does not", function()
		local seen = started({ "@...v" })
		local unseen = started(ROWS)

		run(seen, 0.5)
		run(unseen, 0.5)

		assert.is_true(seen:getVillains()[1]:getDoing() ~= nil)
		assert.is_nil(unseen:getVillains()[1]:getDoing())
	end)

	it("drops at once an attack order on one the team has never seen", function()
		local incident = started(ROWS)
		local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		incident:orderAttack(villain)

		incident:update(0.05)

		assert.is_nil(hero:getOrderedTarget())
	end)
end)

describe("Incident patrols", function()
	--- Always the longest rest and the last tile of the room
	---@param m integer?
	---@return number
	local function last(m)
		return m or 1
	end

	---@param incident Incident
	---@param seconds number
	local function run(incident, seconds)
		for _ = 1, seconds * 20 do
			incident:update(0.05)
		end
	end

	---@param rows string[]
	---@param stopType MissionStopType?
	---@return Incident
	local function patrolled(rows, stopType)
		return Incident.new(Layout.new(rows), testHeroes.squad(1), stopType or "combat", nil, last)
	end

	-- The wall keeps the hero and the villain out of each other's sight
	local ROWS = { "@#v...", ".#....", ".#...." }

	it("walks a villain to a tile of its room after a rest, slower than it chases", function()
		local incident = patrolled(ROWS)
		local villain = incident:getVillains()[1]

		run(incident, 2)
		assert.are.same(Vec2.new(3, 1), villain:getPosition())

		run(incident, 1.5)
		local x = villain:getPosition():xy()
		assert.is_true(x > 3 and x < 4.5)

		run(incident, 5)
		assert.are.same(Vec2.new(6, 3), villain:getPosition())
	end)

	it("leaves the boss where it is", function()
		local incident = patrolled({ "@#B...", ".#....", ".#...." }, "boss")

		run(incident, 10)

		assert.are.same(Vec2.new(3, 1), incident:getBoss():getPosition())
	end)

	it("takes a villain back to its own room once it has lost the heroes", function()
		local rows = {}
		for y = 1, 10 do
			local row = y == 1 and "@" .. ("."):rep(10) .. "v" or ("."):rep(12)
			rows[y] = row .. ("."):rep(60)
		end
		-- A second hero walled into the far corner, so that the incident is not lost with the first
		rows[9] = rows[9]:sub(1, 70) .. "##"
		rows[10] = rows[10]:sub(1, 70) .. "#@"
		local layout = Layout.new(rows, { ["1,1"] = 1, ["2,1"] = 2, ["3,1"] = 3, ["4,1"] = 4 })
		local incident = Incident.new(layout, testHeroes.squad(2), "combat", nil, last)
		local villain, hero = incident:getVillains()[1], incident:getHeroes()[1]

		---@return integer?
		local function roomOfVillain()
			local x, y = villain:getPosition():xy()
			return layout:getRoom(math.floor(x + 0.5), math.floor(y + 0.5))
		end

		-- Draws the villain into the next room, then leaves it nobody to chase
		hero:getLoadout():choose("guard")
		hero:getLoadout():choose("basic_strike") -- Too weak to defeat it on the way
		-- Well below it, as it comes for the hero on sight and would be met head on
		for _, tile in ipairs({ Vec2.new(7, 8), Vec2.new(14, 10), Vec2.new(20, 10), Vec2.new(26, 10) }) do
			assert.is_true(incident:orderMove(tile))
			run(incident, 2)
		end
		assert.are.equal(2, roomOfVillain())

		hero:takeDamage(hero:getMaxHealth())
		run(incident, 40)

		assert.are.equal(1, roomOfVillain())
	end)

end)

describe("Incident with people in the way", function()
	--- A rescue along a corridor one tile wide, so that there is no way round anyone
	---@param row string
	---@return Incident
	local function corridor(row)
		local layout = Layout.new({ row })
		local incident = Incident.new(layout, testHeroes.squad(#layout:getStarts()), "rescue", 1000, testHeroes.noLuck)
		testHeroes.set(incident:getHeroes(), "fight")
		testHeroes.set({ incident:getHeroes()[1] }, "objective")
		return incident
	end

	---@param incident Incident
	---@param seconds number
	local function run(incident, seconds)
		for _ = 1, seconds * 10 do
			incident:update(0.1)
		end
	end

	it("walks a hero past another to reach a civilian", function()
		local incident = corridor("@@...c")

		run(incident, 8)

		assert.is_true(incident:getCivilians()[1]:isSaved())
		assert.are.same(Vec2.new(2, 1), incident:getHeroes()[2]:getPosition())
	end)

	it("has a hero attack a villain that is in the only way, then carry on", function()
		local incident = corridor("@.v..c")

		run(incident, 30)

		assert.is_false(incident:getVillains()[1]:isAlive())
		assert.is_true(incident:getCivilians()[1]:isSaved())
	end)
end)
