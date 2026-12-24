local Controls = require("game.incident.controls")
local HeroStatus = require("game.incident.hero_status")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local PriorityGrid = require("game.incident.priority_grid")
local Squad = require("game.squad")
local testHeroes = require("spec.heroes")
local UnitSetup = require("game.incident.unit_setup")

testHeroes.plainVillains()

local HEALER = { "basic_strike", "guard", "first_aid", "field_medicine" }
local FIGHTER = { "basic_strike", "guard", "first_aid" }

--- Heroes with healing abilities or without, and villains who stand still and hit whom they are next
--- to. Nobody explores.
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
	for _, hero in ipairs(incident:getHeroes()) do
		hero:getTactics():set("explore", nil)
	end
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

--- Keeps the villains from attacking again
---@param incident Incident
local function disarm(incident)
	for _, villain in ipairs(incident:getVillains()) do
		villain:getTactics():setAll({})
	end
end

---@param unit Unit
---@param other Unit
---@return number
local function apart(unit, other)
	local x, y = unit:getPosition():xy()
	local otherX, otherY = other:getPosition():xy()
	return math.max(math.abs(otherX - x), math.abs(otherY - y))
end

describe("Reactions", function()
	it("start as the role has them, healers fleeing and fighters fighting back", function()
		local incident = newIncident({ "@@......v" }, { "healer", "fighter" })

		assert.are.equal("flee", incident:getHeroes()[1]:getTactics():getReaction())
		assert.are.equal("fight", incident:getHeroes()[2]:getTactics():getReaction())
	end)

	it("have villains fight back, but for their healers, who ignore it", function()
		for role, reaction in pairs({ dps = "fight", tank = "fight", scout = "fight", healer = "ignore" }) do
			assert.are.equal(reaction, testHeroes.villain(role).reaction, role)
		end
	end)

	it("are saved with the hero, and a hero saved without one has their role's", function()
		local hero = newIncident({ "@......v" }, { "healer" }):getHeroes()[1]

		UnitSetup.apply(hero, { priorities = { heal = 1 } })
		assert.are.equal("flee", hero:getTactics():getReaction())

		hero:getTactics():setReaction("ignore")
		local setup = UnitSetup.of(hero)
		hero:getTactics():setReaction("fight")
		UnitSetup.apply(hero, setup)
		assert.are.equal("ignore", hero:getTactics():getReaction())
	end)

	it("go round in the grid, either way", function()
		assert.are.equal("ignore", PriorityGrid.nextReaction("fight"))
		assert.are.equal("flee", PriorityGrid.nextReaction("ignore"))
		assert.are.equal("fight", PriorityGrid.nextReaction("flee"))
		assert.are.equal("flee", PriorityGrid.nextReaction("fight", true))
	end)

	it("are changed by a click in the last column, which keeps clear of the hero panels", function()
		local incident = newIncident({ "@......v" })
		local squad = testHeroes.squad(1)
		local controls = Controls.new(incident, 1280, 720, {}, squad:getMembers())
		local bounds = PriorityGrid.new(1280, 720, 1):cellBounds(1, 8)
		local x, y, width = bounds:getValues()
		assert.is_true(x + width < 1280 - 338)

		controls:toggleGrid()
		assert.is_true(controls:click(x + 1, y + 1))

		assert.are.equal("ignore", incident:getHeroes()[1]:getTactics():getReaction())
	end)

	it("are over 3 seconds after the last attack", function()
		local incident = newIncident({ "@v" })
		local hero = incident:getHeroes()[1]
		hero:getTactics():setAll({})

		run(incident, 0.1)
		assert.are.equal("fight", incident:getResponse(hero))
		disarm(incident)

		run(incident, 2)
		assert.are.equal("fight", incident:getResponse(hero))
		run(incident, 2)
		assert.is_nil(incident:getResponse(hero))
	end)

	it("do nothing for one who ignores attacks", function()
		local incident = newIncident({ "@v" })
		local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		hero:getTactics():setAll({})
		hero:getTactics():setReaction("ignore")

		run(incident, 3)

		assert.are.equal(villain:getMaxHealth(), villain:getHealth())
		assert.is_nil(incident:getResponse(hero))
	end)
end)

describe("Fighting back", function()
	it("goes for the attacker, with attack off", function()
		local incident = newIncident({ "@v" })
		local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		hero:getTactics():setAll({})

		run(incident, 1)

		assert.is_true(villain:getHealth() < villain:getMaxHealth())
		assert.are.equal("Fighting back", HeroStatus.describeMode(hero, incident:getResponse(hero)))
	end)

	it("leaves a civilian it chose to save, but not one it was told to", function()
		for ordered, doing in pairs({ [false] = "attack", [true] = "save" }) do
			local layout = Layout.new({ "@.....c", "v......" })
			local squad = testHeroes.squad(1)
			local incident = Incident.new(layout, squad, "rescue", 60, testHeroes.noLuck)
			local hero = incident:getHeroes()[1]
			hero:getTactics():setAll({ save = 1 })
			if ordered then
				incident:orderSave(incident:getCivilians()[1])
			end

			run(incident, 2)

			assert.are.equal(doing, hero:getDoing())
			assert.are.equal(ordered, hero:getRescue() ~= nil)
		end
	end)

	it("keeps the target of one already attacking", function()
		local incident = newIncident({ "v@.", "..v" })
		local hero = incident:getHeroes()[1]
		local first, second = incident:getVillains()[1], incident:getVillains()[2]
		second:getTactics():setAll({})
		incident:orderAttack(second)
		run(incident, 1)

		assert.are.equal(first:getMaxHealth(), first:getHealth())
		assert.is_nil(incident:getResponse(hero))
	end)
end)

describe("Fleeing", function()
	it("runs to a friend who is fighting, without attacking", function()
		local incident = newIncident({ "...........", "v@.......@v", "..........." }, { "healer", "fighter" })
		local healer, friend = incident:getHeroes()[1], incident:getHeroes()[2]
		local villain = incident:getVillains()[1]

		run(incident, 0.1)
		assert.are.equal("Fleeing", HeroStatus.describeMode(healer, incident:getResponse(healer)))
		-- It hit out before it was first attacked
		local health = villain:getHealth()
		run(incident, 4)

		assert.are.equal(1, apart(healer, friend))
		assert.are.equal(health, villain:getHealth())
	end)

	it("runs away from the enemies with no friend fighting", function()
		local incident = newIncident({ "v@............" }, { "healer" })
		local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		hero:getTactics():set("attack", nil)

		-- One corridor, so the only way is from the attacker
		run(incident, 4)

		assert.is_true(apart(hero, villain) >= 9)
		assert.is_nil(incident:getResponse(hero))
	end)

	it("gets one out from next to an enemy, though a friend beside them is fighting", function()
		-- Each has a villain on them, and there is room beside the friend away from both
		local incident = newIncident({ "......", "......", "v@@...", "...v.." }, { "healer", "fighter" })
		local healer, friend = incident:getHeroes()[1], incident:getHeroes()[2]
		local villain = incident:getVillains()[1]
		assert.are.equal(1, apart(healer, villain))
		assert.are.equal(1, apart(healer, friend))

		run(incident, 3)

		assert.is_true(apart(healer, villain) > 1)
		assert.are.equal(1, apart(healer, friend))
	end)

	it("goes round an enemy rather than next to them", function()
		local rows = { "..........", "v@..v....@", "..........", ".........." }
		local incident = newIncident(rows, { "healer", "fighter" })
		local healer, friend = incident:getHeroes()[1], incident:getHeroes()[2]
		local inWay = incident:getVillains()[2]
		inWay:getTactics():setAll({})
		healer:getTactics():set("attack", nil)
		friend.update = function() end
		local nearest = math.huge

		run(incident, 4, function()
			friend:setDoing("attack")
			nearest = math.min(nearest, apart(healer, inWay))
		end)

		assert.is_true(nearest >= 2)
		assert.is_true(apart(healer, friend) <= 2)
	end)

	it("is not done by one who is cornered, who goes by their priorities", function()
		local incident = newIncident({ "@v....." }, { "healer" })
		local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]

		run(incident, 3, function()
			assert.is_nil(incident:getResponse(hero))
		end)

		assert.is_true(villain:getHealth() < villain:getMaxHealth())
	end)

	it("gives way to a move order", function()
		local incident = newIncident({ "v@.......", "........." }, { "healer" })
		local hero = incident:getHeroes()[1]
		run(incident, 0.1)

		incident:orderMove(hero:getNextTile())
		incident:update(1)
		incident:update(0.05)

		assert.are.equal("flee", incident:getResponse(hero))
		incident:orderAttack(incident:getVillains()[1])
		incident:update(0.05)
		assert.is_nil(incident:getResponse(hero))
	end)

	it("ends beside a friend, where a healer goes back to healing without turning back and forth", function()
		local rows = { "..........", "..........", ".....@v@..", "..........", ".........." }
		local incident = newIncident(rows, { "healer", "fighter" })
		local healer, friend = incident:getHeroes()[1], incident:getHeroes()[2]
		friend:takeDamage(friend:getMaxHealth() / 2)
		local started, last = 0, nil

		run(incident, 5, function()
			local response = incident:getResponse(healer)
			if response == "flee" and last ~= "flee" then
				started = started + 1
			end
			last = response
		end)

		assert.are.equal(1, started)
		assert.are.equal("heal", healer:getDoing())
		assert.is_nil(incident:getResponse(healer))
	end)
end)

describe("The panel", function()
	it("says when one set to heal has no Focus left to", function()
		local incident = newIncident({ "@@.....v" }, { "healer", "fighter" })
		local healer, fighter = incident:getHeroes()[1], incident:getHeroes()[2]
		assert.is_nil(HeroStatus.describeLack(healer))

		local focus = healer:getEnergy():getPool("focus")
		focus:spend(focus:get())
		assert.are.equal("No Focus to heal", HeroStatus.describeLack(healer))
		-- One with only first aid never could
		assert.is_nil(HeroStatus.describeLack(fighter))

		healer:getTactics():set("heal", nil)
		assert.is_nil(HeroStatus.describeLack(healer))
	end)
end)
