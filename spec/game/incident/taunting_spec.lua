local Vec2 = require("core.math.vec2")
local Unit = require("game.incident.unit")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local UnitSetup = require("game.incident.unit_setup")
local testHeroes = require("spec.heroes")
local Squad = require("game.squad")

testHeroes.plainVillains()

local ABILITIES = { "basic_strike", "guard", "first_aid", "taunt" }

---@param rows string[]
---@return Incident
local function newIncident(rows)
	local layout = Layout.new(rows)
	local profiles = {}
	for index = 1, #layout:getStarts() do
		profiles[index] = testHeroes.profile(nil, ABILITIES)
	end
	return Incident.new(layout, Squad.new(profiles), "combat", nil, testHeroes.noLuck)
end

---@param incident Incident
---@param seconds number
local function run(incident, seconds)
	for _ = 1, seconds * 20 do
		incident:update(0.05)
	end
end

--- Those of the events not yet taken that are taunts
---@param incident Incident
---@return CombatEvent[]
local function taunts(incident)
	local found = {}
	for _, event in ipairs(incident:takeCombatEvents()) do
		if event.kind == "taunt" then
			table.insert(found, event)
		end
	end
	return found
end

describe("Taunting", function()
	it("makes an enemy go for the taunter, however near another is", function()
		-- The villain is next to the second hero, who only stands there
		local incident = newIncident({ "@.@v", "...." })
		local taunter, other = incident:getHeroes()[1], incident:getHeroes()[2]
		taunter:getTactics():setAll({ support = 1 })
		other:getTactics():setAll({})
		local villain = incident:getVillains()[1]
		taunter:takeDamage(1)

		run(incident, 3)

		assert.is_true(incident:isTaunted(villain))
		assert.is_true(taunter:getHealth() < 99)
	end)

	it("is used again only once it has worn off", function()
		local incident = newIncident({ "@.#v" })
		local hero = incident:getHeroes()[1]
		hero:getTactics():setAll({ support = 1 })
		local villain = incident:getVillains()[1]

		incident:update(0.05)
		assert.is_false(incident:isTaunted(villain)) -- A wall is in the way

		incident = newIncident({ "@..v" })
		hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		hero:getTactics():setAll({ support = 1 })
		hero:getTactics():setReaction("ignore")

		incident:update(0.05)
		local events = taunts(incident)
		assert.are.equal(1, #events)
		assert.are.equal(villain, events[1].targets[1])

		run(incident, 9)
		assert.are.equal(0, #taunts(incident))

		run(incident, 2)
		assert.are.equal(1, #taunts(incident))
	end)

	---@return Unit hero One whose stats suggest a tank
	local function tank()
		return Unit.new(Vec2.new(1, 1), testHeroes.profile({ constitution = 14 }))
	end

	it("is off for a DPS villain, and on for a new tank", function()
		assert.are.equal(1, tank():getTactics():get("support"))
		assert.is_nil(newIncident({ "@v" }):getVillains()[1]:getTactics():get("support"))
	end)

	it("is turned on for a tank set up before there was support", function()
		local hero = tank()

		UnitSetup.apply(hero, { priorities = { attack = 1 }, attack = "basic_strike", support = "first_aid" })

		assert.are.same({ attack = 1, support = 1, explore = 4 }, hero:getTactics():getAll())
	end)

	it("stays off for a hero who turned it off", function()
		local hero = newIncident({ "@v" }):getHeroes()[1]
		hero:getTactics():setAll({ attack = 1 })

		UnitSetup.apply(hero, UnitSetup.of(hero))

		assert.are.same({ attack = 1 }, hero:getTactics():getAll())
	end)
end)
