local HeroPanel = require("game.incident.hero_panel")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local Noticing = require("game.incident.noticing")
local testHeroes = require("spec.heroes")
local UnitSetup = require("game.incident.unit_setup")

testHeroes.plainVillains()

--- What the next roll to notice comes out as: 1 notices nobody, 0 notices at once
local roll = 1

---@param m integer?
---@return number
local function random(m)
	return m or roll
end

---@param incident Incident
---@param seconds number
local function run(incident, seconds)
	for _ = 1, seconds * 20 do
		incident:update(0.05)
	end
end

---@param unit Unit
---@param x number
---@param y number
local function place(unit, x, y)
	local fromX, fromY = unit:getPosition():xy()
	unit:getPosition():move(x - fromX, y - fromY)
end

--- A villain who stays put and does nothing
---@param villain Unit
local function still(villain)
	villain:getTactics():setAll({})
	villain:getPatrol():finish(villain)
	villain.update = function() end
end

--- A hero out of sight of a villain round a wall, who sneaks first
---@return Incident incident
---@return Unit hero
---@return Unit villain
local function newIncident()
	local rows = { "@...#....v", "....#.....", "....#.....", ".........." }
	local incident = Incident.new(Layout.new(rows), testHeroes.squad(1), "combat", nil, random)
	local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
	hero:getTactics():setAll({ sneak = 1 })
	still(villain)
	incident:update(0.05)
	return incident, hero, villain
end

---@param events CombatEvent[]
---@return integer
local function countNoticed(events)
	local count = 0
	for _, event in ipairs(events) do
		count = count + (event.kind == "noticed" and 1 or 0)
	end

	return count
end

describe("Stealth", function()
	before_each(function()
		roll = 1
	end)

	it("derives stealth from Dexterity most and perception from Wisdom, buffs counted", function()
		local incident = newIncident()
		local attributes = incident:getHeroes()[1]:getAttributes()
		attributes:setSneak(nil)
		assert.are.equal(10, attributes:getStealth())
		assert.are.equal(10, attributes:getPerception())

		attributes:setBonus({ dexterity = 4, wisdom = 2 })

		assert.are.equal(13, attributes:getStealth())
		assert.are.equal(12, attributes:getPerception())
	end)

	it("starts with no enemy looking, raises stealth and slows walking", function()
		local _, hero = newIncident()
		local attributes = hero:getAttributes()

		assert.is_true(attributes:isSneaking())
		assert.are.equal(14, attributes:getStealth())
		assert.is_true(attributes:getSpeed() < attributes:getCharacter().speed)
		assert.are.equal("Sneaking: hidden", HeroPanel.describeCover(hero))
	end)

	it("cannot be started in an enemy's sight", function()
		local incident, hero, villain = newIncident()
		place(villain, 2, 1)
		incident:update(0.05)
		hero:getAttributes():setSneak(nil)

		run(incident, 3)

		assert.is_false(hero:getAttributes():isSneaking())
	end)

	it("keeps an unnoticed hero from the enemy team", function()
		local incident, hero, villain = newIncident()
		place(villain, 1, 4)

		run(incident, 5)

		assert.is_false(villain:getChase():sees(hero))
		assert.is_nil(villain:getChase():lastSeen(hero))
		assert.are.equal(0, countNoticed(incident:takeCombatEvents()))
	end)

	it("has anyone not sneaking noticed at once", function()
		local incident, hero, villain = newIncident()
		hero:getTactics():setAll({})
		hero:getAttributes():setSneak(nil)
		place(villain, 1, 4)

		incident:update(0.05)

		assert.is_true(villain:getChase():sees(hero))
	end)

	it("says once when someone is noticed, and hides them again after a few seconds out of sight", function()
		local incident, hero, villain = newIncident()
		roll = 0
		place(villain, 1, 4)
		run(incident, 1)

		assert.is_true(villain:getChase():sees(hero))
		assert.are.equal("Sneaking: noticed", HeroPanel.describeCover(hero))
		assert.are.equal(1, countNoticed(incident:takeCombatEvents()))

		roll = 1
		place(villain, 10, 1)
		run(incident, 1)
		assert.is_true(hero:getCover():isNoticed())
		run(incident, 3)

		assert.is_false(hero:getCover():isNoticed())
		place(villain, 1, 4)
		incident:update(0.05)
		assert.is_false(villain:getChase():sees(hero))
	end)

	it("rolls again only after a while, or on coming much closer", function()
		local incident, hero, villain = newIncident()
		place(hero, 1, 4)
		place(villain, 10, 4)
		incident:update(0.05)
		roll = 0

		run(incident, 1)
		assert.is_false(hero:getCover():isNoticed())
		place(villain, 6, 4)
		incident:update(0.05)

		assert.is_true(hero:getCover():isNoticed())
	end)

	it("hides a sneaking villain from the player", function()
		local incident, hero, villain = newIncident()
		hero:getTactics():setAll({ attack = 1 })
		villain:getAttributes():setSneak(4)
		place(villain, 3, 1)

		run(incident, 1)

		local x, y = villain:getPosition():xy()
		assert.is_false(incident:isShown(villain))
		assert.is_nil(incident:villainAt(x, y))
		assert.is_nil(hero:getChase():getQuarry())
	end)

	it("is given away by attacking", function()
		local incident, hero, villain = newIncident()
		hero:getTactics():setAll({ attack = 1 })
		villain:getAttributes():setSneak(4)
		place(villain, 2, 1)
		incident:update(0.05)
		assert.is_false(incident:isShown(villain))

		villain:getTactics():setAll({ attack = 1 })
		villain.update = nil
		run(incident, 1)

		assert.is_true(incident:isShown(villain))
		assert.is_true(hero:getChase():sees(villain))
	end)

	it("is given away only to enemies, not to another team on the same side", function()
		-- Rooms are 12 tiles wide, so the two villains are in teams of their own
		local rows = { "#@v.........v...........", ".#......................" }
		local layout = Layout.new(rows, { ["1,1"] = 1, ["2,1"] = 2 })
		local incident = Incident.new(layout, testHeroes.squad(1), "combat", nil, random)
		local hero, attacker = incident:getHeroes()[1], incident:getVillains()[1]
		hero:getTactics():setAll({})
		still(incident:getVillains()[2])
		run(incident, 0.5)
		assert.is_true(hero:getHealth() < hero:getMaxHealth())

		-- The hero is walled in, out of sight of both
		place(hero, 1, 2)
		still(attacker)
		run(incident, 4)

		assert.is_false(attacker:getCover():isNoticed())
		assert.is_false(attacker:getCover():isWatched())
	end)

	it("is not given away by one who has not been noticed, passing by", function()
		local incident, hero, villain = newIncident()
		hero:getTactics():setAll({ attack = 4 })
		place(villain, 2, 2)
		incident:orderMove(require("core.math.vec2").new(4, 1))

		run(incident, 1)

		assert.are.equal(villain:getMaxHealth(), villain:getHealth())
	end)

	it("starts off for a hero saved before there was sneaking, whatever the role", function()
		local _, hero = newIncident()

		UnitSetup.apply(hero, { priorities = { explore = 2 }, explores = true, heal = "first_aid" })

		assert.is_nil(hero:getTactics():get("sneak"))
	end)

	it("is more likely noticed from closer, and by the sharper eyed", function()
		assert.is_true(Noticing.chance(4, 14, 1) > 0.5)
		assert.is_true(Noticing.chance(4, 14, 6) < 0.15)
		assert.are.equal(0, Noticing.chance(4, 14, 10))
		assert.is_true(Noticing.chance(10, 14, 3) > Noticing.chance(4, 14, 3))
	end)
end)
