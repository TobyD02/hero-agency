local HeroPanel = require("game.incident.hero_panel")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local testHeroes = require("spec.heroes")
local UnitSetup = require("game.incident.unit_setup")

testHeroes.plainVillains()

-- A wall with a way round it at the bottom, hiding the far side
local HIDDEN = {
	"@...#.....",
	"....#.....",
	"....#.....",
	"..........",
}

---@param m integer?
---@return number
local function noLuck(m)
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
---@return Incident
local function newIncident(rows)
	local layout = Layout.new(rows)
	return Incident.new(layout, testHeroes.squad(#layout:getStarts()), "combat", nil, noLuck)
end

---@param incident Incident
---@param rows string[]
---@return boolean
local function discoveredAll(incident, rows)
	for y, row in ipairs(rows) do
		for x = 1, #row do
			local tile = row:sub(x, x)
			if tile ~= "#" and tile ~= " " and not incident:isDiscovered(x, y) then
				return false
			end
		end
	end

	return true
end

--- A villain who stays put and does nothing
---@param villain Unit
local function still(villain)
	villain:getTactics():setAll({})
	villain.update = function() end
end

describe("Exploring", function()
	it("uncovers the whole layout, and then has nothing to do", function()
		local rows = { "@...#.....", HIDDEN[2], "....#.###.", "......#..." }
		local incident = newIncident(rows)
		local hero = incident:getHeroes()[1]
		hero:getTactics():setAll({ explore = 4 })

		assert.is_false(discoveredAll(incident, rows))
		run(incident, 30)

		assert.is_true(discoveredAll(incident, rows))
		assert.is_nil(hero:getDoing())
		assert.are.equal("Waiting", HeroPanel.describeMode(hero))
	end)

	it("is said on the hero panel", function()
		local incident = newIncident(HIDDEN)
		local hero = incident:getHeroes()[1]

		incident:update(0.05)

		assert.are.equal("Exploring", HeroPanel.describeMode(hero))
	end)

	it("is left to the player when off", function()
		local incident = newIncident(HIDDEN)
		local hero = incident:getHeroes()[1]
		incident:setActionPriority(hero, "explore", nil)

		run(incident, 2)

		assert.are.same({ 1, 1 }, { hero:getPosition():xy() })
	end)

	it("spreads heroes out", function()
		-- Far longer each way than the range of sight, with both starting in the middle
		local side = string.rep(".", 20)
		local incident = newIncident({ side .. "@" .. side, side .. "@" .. side })
		local first, second = incident:getHeroes()[1], incident:getHeroes()[2]

		run(incident, 2)

		local firstX = first:getPosition():xy()
		local secondX = second:getPosition():xy()
		assert.is_true((firstX - 21.5) * (secondX - 21.5) < 0)
	end)

	it("does not turn back once it has chosen between two places alike", function()
		local rows = { string.rep(".", 20) .. "@" .. string.rep(".", 20) }
		local incident = newIncident(rows)
		local hero = incident:getHeroes()[1]

		local xs = {}
		for index = 1, 40 do
			run(incident, 0.1)
			xs[index] = hero:getPosition():xy()
		end

		local direction = xs[#xs] - 21
		for index = 2, #xs do
			assert.is_true((xs[index] - xs[index - 1]) * direction >= 0)
		end
	end)

	it("gives way to attacking an enemy that comes into sight", function()
		local incident = newIncident({ "@...#....v", HIDDEN[2], HIDDEN[3], HIDDEN[4] })
		local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		still(villain)

		incident:update(0.05)
		assert.are.equal("explore", hero:getDoing())

		for _ = 1, 200 do
			incident:update(0.05)
			if incident:isShown(villain) then
				break
			end
		end
		incident:update(0.05)

		assert.are.equal("attack", hero:getDoing())
	end)

	it("has nothing to do with an enemy in sight for one who leaves enemies alone", function()
		local incident = newIncident({ "@..v....................." })
		local hero = incident:getHeroes()[1]
		still(incident:getVillains()[1])
		incident:setActionPriority(hero, "attack", nil)

		run(incident, 1)

		assert.is_nil(hero:getDoing())
		assert.are.same({ 1, 1 }, { hero:getPosition():xy() })
	end)

	it("goes on for them once the enemy in sight is down", function()
		local incident = newIncident({ "@..v....................v" })
		local hero = incident:getHeroes()[1]
		for _, villain in ipairs(incident:getVillains()) do
			still(villain)
		end
		incident:setActionPriority(hero, "attack", nil)
		incident:getVillains()[1]:takeDamage(1000)

		run(incident, 0.5)

		assert.are.equal("explore", hero:getDoing())
	end)

	it("is not open to villains", function()
		local incident = newIncident({ "@...#....v", HIDDEN[2], HIDDEN[3], HIDDEN[4] })

		assert.is_nil(incident:getVillains()[1]:getTactics():get("explore"))
	end)

	it("is turned on once for a hero set up before there was exploring", function()
		local hero = newIncident({ "@" }):getHeroes()[1]

		UnitSetup.apply(hero, { priorities = { attack = 1 }, heal = "first_aid" })
		assert.are.equal(4, hero:getTactics():get("explore"))

		hero:getTactics():set("explore", nil)
		local setup = UnitSetup.of(hero)
		hero = newIncident({ "@" }):getHeroes()[1]
		UnitSetup.apply(hero, setup)

		assert.is_nil(hero:getTactics():get("explore"))
	end)
end)
