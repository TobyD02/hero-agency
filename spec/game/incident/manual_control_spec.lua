local bindings = require("game.config.bindings")
local Controls = require("game.incident.controls")
local HeroColumn = require("game.incident.hero_column")
local HeroStatus = require("game.incident.hero_status")
local Incident = require("game.incident.incident")
local Input = require("core.input.input")
local Layout = require("game.incident.layout")
local OrderMarks = require("game.incident.order_marks")
local Squad = require("game.squad")
local testHeroes = require("spec.heroes")
local UnitSetup = require("game.incident.unit_setup")
local Vec2 = require("core.math.vec2")
local WorldClicks = require("game.incident.world_clicks")

testHeroes.plainVillains()

local HEALER = { "basic_strike", "guard", "first_aid", "field_medicine" }
local FIGHTER = { "basic_strike", "guard", "first_aid" }

--- Heroes with healing abilities or without, and villains who stand still and hit whom they are next
--- to. The heroes keep their usual priorities.
---@param rows string[]
---@param kinds ("healer"|"fighter")[]? One to each hero, fighters if left out
---@return Incident
local function newIncident(rows, kinds)
	local layout = Layout.new(rows)
	local profiles = {}
	for index = 1, #layout:getStarts() do
		local healer = kinds and kinds[index] == "healer"
		profiles[index] = testHeroes.profile(nil, healer and HEALER or FIGHTER)
	end
	local incident = Incident.new(layout, Squad.new(profiles), "combat", nil, testHeroes.noLuck)
	for _, villain in ipairs(incident:getVillains()) do
		villain:getTactics():setAll({ attack = 1 })
		villain:getTactics():setReaction("ignore")
		villain:getPatrol():finish(villain)
		local update = villain.update
		villain.update = function(self, dt)
			local path = self:getPath()
			for index = #path, 1, -1 do
				path[index] = nil
			end
			update(self, dt)
		end
	end
	return incident
end

---@param incident Incident
---@param seconds number
---@param each fun()?
local function run(incident, seconds, each)
	for _ = 1, seconds * 20 do
		incident:update(0.05)
		if each then
			each()
		end
	end
end

--- Keeps the villains from attacking
---@param incident Incident
local function disarm(incident)
	for _, villain in ipairs(incident:getVillains()) do
		villain:getTactics():setAll({})
	end
end

--- Turns Auto off for every hero
---@param incident Incident
local function allManual(incident)
	for _, hero in ipairs(incident:getHeroes()) do
		incident:toggleAuto(hero)
	end
end

---@param unit Unit
---@param x number
---@param y number
local function assertAt(unit, x, y)
	assert.are.same(Vec2.new(x, y), unit:getPosition())
end

---@param unit Unit
---@return string[]
local function kindsOf(unit)
	local kinds = {}
	for index, order in ipairs(unit:getInstructions():getAll()) do
		kinds[index] = order.kind
	end
	return kinds
end

describe("A hero with Auto off", function()
	it("starts each incident on auto, which is not saved", function()
		local hero = newIncident({ "@......v" }):getHeroes()[1]

		assert.is_true(hero:isAuto())
		hero:setAuto(false)
		assert.is_nil(rawget(UnitSetup.of(hero), "auto"))
		assert.is_true(newIncident({ "@......v" }):getHeroes()[1]:isAuto())
	end)

	it("neither attacks, blocks nor reacts, though it can still avoid hits", function()
		for _, reaction in ipairs({ "fight", "flee" }) do
			local incident = newIncident({ "@v....." })
			local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
			hero:getTactics():setReaction(reaction)
			incident:toggleAuto(hero)

			run(incident, 4, function()
				assert.is_nil(hero:getDoing())
				assert.is_nil(incident:getResponse(hero))
			end)

			assertAt(hero, 1, 1)
			assert.are.equal(villain:getMaxHealth(), villain:getHealth())
			assert.is_true(hero:getAvoidChance() > 0)
		end
	end)

	it("does not explore, follow or sneak", function()
		local incident = newIncident({ "@@.....#v", ".........", "#########" }, { "healer", "fighter" })
		allManual(incident)

		run(incident, 3)

		assertAt(incident:getHeroes()[1], 1, 1)
		assertAt(incident:getHeroes()[2], 2, 1)

		local scoutRows = { "@.........#v" }
		local layout = Layout.new(scoutRows)
		local profile = testHeroes.profile(nil, { "basic_strike", "shadow_walk" })
		local alone = Incident.new(layout, Squad.new({ profile }), "combat", nil, testHeroes.noLuck)
		local hero = alone:getHeroes()[1]
		alone:toggleAuto(hero)
		alone:orderMove(Vec2.new(5, 1))
		run(alone, 1)
		assert.is_false(hero:getAttributes():isSneaking())
	end)

	it("does nothing in passing on a move", function()
		local incident = newIncident({ ".v....", "@.....", "......" })
		local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		disarm(incident)
		incident:toggleAuto(hero)

		incident:orderMove(Vec2.new(6, 2))
		run(incident, 5)

		assertAt(hero, 6, 2)
		assert.are.equal(villain:getMaxHealth(), villain:getHealth())
	end)

	it("is not moved by a taunt", function()
		local incident = newIncident({ "@....v" })
		local hero = incident:getHeroes()[1]
		disarm(incident)
		incident:toggleAuto(hero)
		-- What a villain's taunt does
		incident._effects.taunts:apply(hero, incident:getVillains()[1], 10)

		run(incident, 3)

		assertAt(hero, 1, 1)
	end)

	it("hits only whom it was ordered to, and blocks between hits if it takes turns", function()
		local incident = newIncident({ "v@v" })
		local hero = incident:getHeroes()[1]
		local other, target = incident:getVillains()[1], incident:getVillains()[2]
		hero:getTactics():setAll({ attack = 1, block = 1 })
		incident:toggleAuto(hero)
		incident:orderAttack(target)
		local blocked = false

		run(incident, 2, function()
			blocked = blocked or hero:getDoing() == "block"
		end)

		assert.is_true(blocked)
		assert.is_true(target:getHealth() < target:getMaxHealth())
		assert.are.equal(other:getMaxHealth(), other:getHealth())
	end)

	it("stops what it was doing by itself when turned off, finishing a step under way", function()
		local incident = newIncident({ "@............#v" })
		local hero = incident:getHeroes()[1]
		run(incident, 0.1)
		assert.are.equal("explore", hero:getDoing())
		local nextTile = hero:getNextTile()

		incident:toggleAuto(hero)

		assert.are.equal("Waiting", HeroStatus.describeMode(hero))
		assert.are.same(nextTile, hero:getDestination())
		run(incident, 2)
		assert.are.same(nextTile, hero:getPosition())
	end)

	it("carries on with its orders when turned off or on", function()
		local incident = newIncident({ "@............#v" })
		local hero = incident:getHeroes()[1]
		incident:orderMove(Vec2.new(4, 1))
		incident:orderMove(Vec2.new(7, 1), true)

		incident:toggleAuto(hero)
		run(incident, 0.1)
		incident:toggleAuto(hero)
		assert.are.same({ "move", "move" }, kindsOf(hero))
		incident:toggleAuto(hero)
		run(incident, 5)

		assertAt(hero, 7, 1)
	end)

	it("is healed by a friend, having been sent away, and does not go back to the fight", function()
		local incident = newIncident({ "v@.........", "..........@" }, { "fighter", "healer" })
		local hurt, healer = incident:getHeroes()[1], incident:getHeroes()[2]
		local villain = incident:getVillains()[1]
		healer:getTactics():set("attack", nil)
		hurt:takeDamage(hurt:getMaxHealth() - 5)
		incident:toggleAuto(hurt)
		incident:orderMove(Vec2.new(8, 1))
		disarm(incident)

		run(incident, 20)

		assertAt(hurt, 8, 1)
		assert.are.equal(hurt:getMaxHealth(), hurt:getHealth())
		assert.are.equal(villain:getMaxHealth(), villain:getHealth())
		assert.are.equal("Waiting", HeroStatus.describeMode(hurt))
	end)

	it("saves a civilian it is told to", function()
		local layout = Layout.new({ "@....c..#v", "c........." })
		local incident = Incident.new(layout, testHeroes.squad(1), "rescue", 60, testHeroes.noLuck)
		local hero, civilian = incident:getHeroes()[1], incident:getCivilians()[1]
		incident:toggleAuto(hero)

		incident:orderSave(civilian)
		run(incident, 12)

		assert.is_true(civilian:isSaved())
		assert.are.same({}, kindsOf(hero))
		assert.are.equal("Waiting", HeroStatus.describeMode(hero))
	end)

	it("says it is waiting only with nothing to do", function()
		local incident = newIncident({ "@............#v" })
		local hero = incident:getHeroes()[1]
		incident:toggleAuto(hero)
		assert.are.equal("Waiting", HeroStatus.describeMode(hero))

		incident:orderMove(Vec2.new(4, 1))
		assert.are.equal("Moving", HeroStatus.describeMode(hero))
	end)
end)

describe("Toggling Auto", function()
	it("turns the selected heroes all off if any is on, or else all on", function()
		local incident = newIncident({ "@@.....v" })
		local first, second = incident:getHeroes()[1], incident:getHeroes()[2]
		incident:toggleSelectAll()
		incident:toggleAuto(second)

		incident:toggleAuto()
		assert.is_false(first:isAuto())
		assert.is_false(second:isAuto())

		incident:toggleAuto()
		assert.is_true(first:isAuto())
		assert.is_true(second:isAuto())
	end)

	it("is done for one hero by the button on their panel", function()
		local incident = newIncident({ "@@.....v" })
		local squad = testHeroes.squad(2)
		local controls = Controls.new(incident, 1280, 720, {}, squad:getMembers())
		local column = HeroColumn.new(1280, incident:getGroups():getAll())
		local x, y = assert(column:layoutOf(incident:getHeroes()[2])).auto:getValues()

		assert.is_true(controls:click(x + 1, y + 1))

		assert.is_true(incident:getHeroes()[1]:isAuto())
		assert.is_false(incident:getHeroes()[2]:isAuto())
		assert.are.equal(incident:getHeroes()[1], incident:getSelected()[1])
	end)

	it("has a key, and right clicks to treat that leave a right drag panning", function()
		local held = false
		local input = Input.new(bindings, function()
			return held
		end)

		assert.are.equal("toggle_auto", input:keypressed("t").name)
		input:mousepressed(10, 10, 2)
		assert.are.equal("treat", input:mousereleased(10, 10, 2).name)
		input:mousepressed(10, 10, 2)
		assert.are.equal("pan", input:mousereleased(100, 10, 2).name)
		held = true
		input:mousepressed(10, 10, 2)
		assert.are.equal("queue_treat", input:mousereleased(10, 10, 2).name)
	end)
end)

describe("A treat order", function()
	it("gives first aid to one who is down and then heals them until they are well", function()
		local incident = newIncident({ "@.....@.#v" }, { "healer", "fighter" })
		local healer, friend = incident:getHeroes()[1], incident:getHeroes()[2]
		incident:toggleAuto(healer)
		incident:toggleAuto(friend)
		friend:takeDamage(friend:getMaxHealth())

		WorldClicks.treat(incident, 7, 1)
		run(incident, 20)

		assert.are.equal(friend:getMaxHealth(), friend:getHealth())
		assert.are.same({}, kindsOf(healer))
		assert.are.equal("Waiting", HeroStatus.describeMode(healer))
	end)

	it("works on oneself", function()
		local incident = newIncident({ "@.....#v" }, { "healer" })
		local healer = incident:getHeroes()[1]
		healer:takeDamage(20)
		incident:toggleAuto(healer)

		WorldClicks.treat(incident, 1, 1)
		run(incident, 6)

		assert.are.equal(healer:getMaxHealth(), healer:getHealth())
		assert.are.same({}, kindsOf(healer))
	end)

	it("is over once nothing more can be done for want of Focus or a healing ability", function()
		local incident = newIncident({ "@@....#v" }, { "healer", "fighter" })
		local healer, friend = incident:getHeroes()[1], incident:getHeroes()[2]
		friend:takeDamage(friend:getMaxHealth() - 1)
		local focus = healer:getEnergy():getPool("focus")
		focus:spend(focus:get())
		incident:toggleAuto(healer)

		incident:orderTreat(friend)
		run(incident, 0.05)

		assert.are.same({}, kindsOf(healer))
		-- A fighter has only first aid, and a healthy friend needs nothing
		incident:select(friend)
		incident:orderTreat(healer)
		run(incident, 0.05)
		assert.are.same({}, kindsOf(friend))
	end)

	it("is not over for a cooldown", function()
		local incident = newIncident({ "@@....#v" }, { "healer", "fighter" })
		local healer, friend = incident:getHeroes()[1], incident:getHeroes()[2]
		friend:takeDamage(friend:getMaxHealth() - 1)
		incident:toggleAuto(healer)
		incident:orderTreat(friend)

		run(incident, 0.5)

		assert.is_true(friend:getHealth() < friend:getMaxHealth())
		assert.are.same({ "treat" }, kindsOf(healer))
	end)

	it("is for the one who is up where a downed one shares the tile", function()
		local incident = newIncident({ "@@@...#v" })
		local first, second = incident:getHeroes()[2], incident:getHeroes()[3]
		first:takeDamage(first:getMaxHealth())
		assert.are.equal(first, incident:friendAt(2, 1))

		second.getPosition = function()
			return Vec2.new(2, 1)
		end

		assert.are.equal(second, incident:friendAt(2, 1))
		assert.are.equal(second, incident:heroAt(2, 1))
	end)
end)

describe("Queued orders", function()
	it("are worked through, a move, an attack and a treat, and then auto goes on", function()
		-- A second villain out of the way keeps the incident going
		local incident = newIncident({ "@.......v....#v", "@.............." }, { "healer", "fighter" })
		local healer, friend = incident:getHeroes()[1], incident:getHeroes()[2]
		local villain = incident:getVillains()[1]
		disarm(incident)
		friend:takeDamage(30)
		allManual(incident)
		incident:select(healer)

		WorldClicks.click(incident, 7, 1, true)
		WorldClicks.click(incident, 9, 1, true)
		WorldClicks.treat(incident, 1, 2, true)
		assert.are.same({ "move", "attack", "treat" }, kindsOf(healer))

		local seen = {}
		run(incident, 60, function()
			local order = healer:getInstructions():getCurrent()
			if order and order.kind ~= seen[#seen] then
				table.insert(seen, order.kind)
			end
		end)

		assert.are.same({ "move", "attack", "treat" }, seen)
		assert.is_false(villain:isAlive())
		assert.are.equal(friend:getMaxHealth(), friend:getHealth())
		assert.are.same({}, kindsOf(healer))
	end)

	it("are replaced by a click without shift", function()
		local incident = newIncident({ "@............#v" })
		local hero = incident:getHeroes()[1]
		incident:orderMove(Vec2.new(4, 1))
		incident:orderMove(Vec2.new(7, 1), true)

		WorldClicks.click(incident, 3, 1)

		assert.are.same({ "move" }, kindsOf(hero))
		assert.are.same(Vec2.new(3, 1), hero:getDestination())
	end)

	it("can be given while paused, and show their places", function()
		local incident = newIncident({ "@............#v" })
		local hero = incident:getHeroes()[1]
		incident:getClock():togglePause()

		incident:orderMove(Vec2.new(4, 1), true)
		incident:orderMove(Vec2.new(7, 1), true)

		local places = {}
		for index, order in ipairs(hero:getInstructions():getAll()) do
			places[index] = OrderMarks.placeOf(incident, order)
		end
		assert.are.same({ Vec2.new(4, 1), Vec2.new(7, 1) }, places)
		assert.are.same(Vec2.new(4, 1), hero:getDestination())
	end)

	it("give each hero their own tile, chosen afresh if it is taken when they start", function()
		local incident = newIncident({ "@@@.........#v" })
		local heroes = incident:getHeroes()
		for _, hero in ipairs(heroes) do
			incident:toggleAuto(hero)
		end
		incident:select(heroes[1])
		incident:toggleSelected(heroes[2])
		incident:orderMove(Vec2.new(8, 1), true)
		incident:orderMove(Vec2.new(10, 1), true)
		local first = heroes[1]:getInstructions():getAll()[2].tile --[[@as Vec2]]
		assert.are_not.same(first, heroes[2]:getInstructions():getAll()[2].tile)

		incident:select(heroes[3])
		incident:orderMove(first)
		run(incident, 20)

		assert.are.same(first, heroes[3]:getPosition())
		assert.are_not.same(heroes[1]:getPosition(), heroes[2]:getPosition())
		assert.are_not.same(first, heroes[1]:getPosition())
		assert.are.same({}, kindsOf(heroes[1]))
		assert.are.same({}, kindsOf(heroes[2]))
	end)

	it("drop one that can no longer be done, and start the next with no auto between", function()
		local incident = newIncident({ "v@..........#v" })
		local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		disarm(incident)
		incident:orderAttack(villain)
		incident:orderMove(Vec2.new(6, 1), true)
		villain:takeDamage(villain:getMaxHealth())

		run(incident, 0.05)

		assert.are.same({ "move" }, kindsOf(hero))
		assert.are.same(Vec2.new(6, 1), hero:getDestination())
	end)

	it("drop a save of one saved already", function()
		local layout = Layout.new({ "@......#v", "cc......." })
		local incident = Incident.new(layout, testHeroes.squad(1), "rescue", 60, testHeroes.noLuck)
		local hero, civilian = incident:getHeroes()[1], incident:getCivilians()[1]
		incident:toggleAuto(hero)
		incident:orderMove(Vec2.new(4, 1))
		incident:orderSave(civilian, true)
		incident:orderMove(Vec2.new(6, 1), true)
		civilian.isSaved = function()
			return true
		end

		run(incident, 10)

		assertAt(hero, 6, 1)
		assert.are.same({}, kindsOf(hero))
	end)

	it("are cleared by going down, which leaves Auto as it was", function()
		local incident = newIncident({ "@............#v" })
		local hero = incident:getHeroes()[1]
		incident:toggleAuto(hero)
		incident:orderMove(Vec2.new(4, 1))
		incident:orderMove(Vec2.new(7, 1), true)

		hero:takeDamage(hero:getMaxHealth())
		hero:tendDowned()
		hero:tendDowned()
		hero:tendDowned()

		assert.is_true(hero:isAlive())
		assert.are.same({}, kindsOf(hero))
		assert.is_false(hero:isAuto())
	end)

	it("keep only the moves when a priority is changed", function()
		local incident = newIncident({ "@...........v" })
		local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		disarm(incident)
		run(incident, 0.1)
		incident:getClock():togglePause()
		incident:orderAttack(villain)
		incident:orderMove(Vec2.new(4, 1), true)
		incident:orderAttack(villain, true)

		incident:setActionPriority(hero, "block", 4)

		assert.are.same({ "move" }, kindsOf(hero))
		assert.are.same(Vec2.new(4, 1), hero:getDestination())
	end)

	it("come before auto, which goes on once they are done", function()
		local incident = newIncident({ "@............................#v" })
		local hero = incident:getHeroes()[1]
		incident:orderMove(Vec2.new(2, 1))

		run(incident, 1)

		assert.are.same({}, kindsOf(hero))
		assert.are.equal("explore", hero:getDoing())
	end)
end)
