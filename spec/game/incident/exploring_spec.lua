local HeroStatus = require("game.incident.hero_status")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local testHeroes = require("spec.heroes")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")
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
			if tile ~= "#" and tile ~= " " and not incident:getVisibility():isDiscovered(x, y) then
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
		assert.are.equal("Waiting", HeroStatus.describeMode(hero))
	end)

	it("is said on the hero panel", function()
		local incident = newIncident(HIDDEN)
		local hero = incident:getHeroes()[1]

		incident:update(0.05)

		assert.are.equal("Exploring", HeroStatus.describeMode(hero))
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

describe("Searching", function()
	-- A villain walled in at the far end, whom nobody can reach, so there is always one left
	local END = string.rep(".", 30) .. "#v"

	--- Runs until a tile is in sight, or out of it
	---@param incident Incident
	---@param x number
	---@param y number
	---@param inSight boolean
	---@return boolean reached Whether it came to that within a minute
	local function runUntil(incident, x, y, inSight)
		for _ = 1, 1200 do
			if incident:getVisibility():isInSight(x, y) == inSight then
				return true
			end
			incident:update(0.05)
		end

		return false
	end

	it("goes back over what was seen longest ago, one place after another", function()
		local incident = newIncident({ "@" .. END })
		local hero = incident:getHeroes()[1]
		still(incident:getVillains()[1])

		assert.is_true(runUntil(incident, 30, 1, true))
		assert.is_true(runUntil(incident, 1, 1, false))
		assert.is_true(runUntil(incident, 1, 1, true))
		assert.is_true(runUntil(incident, 30, 1, false))
		assert.is_true(runUntil(incident, 30, 1, true))
		assert.are.equal("explore", hero:getDoing())
	end)

	it("finds a villain standing where it has already been", function()
		local alcove = "######." .. string.rep("#", 26)
		local incident = newIncident({ "@" .. END, alcove, alcove, alcove })
		local villain = incident:getVillains()[1]
		still(villain)
		assert.is_true(runUntil(incident, 30, 1, true))
		assert.is_true(incident:getVisibility():isDiscovered(7, 4))
		assert.is_true(runUntil(incident, 7, 4, false))

		villain:follow({ Vec2.new(7, 4) })
		Unit.update(villain, 1000)
		assert.is_false(incident:isShown(villain))

		assert.is_true(runUntil(incident, 7, 4, true))
		assert.is_true(incident:isShown(villain))
	end)

	it("stops once no villain is left", function()
		local incident = newIncident({ "@" .. END })
		local hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		still(villain)
		incident:getVillains()[1]:takeDamage(1000)

		run(incident, 30)

		assert.is_nil(hero:getDoing())
	end)

	it("spreads heroes out", function()
		local side = string.rep(".", 25)
		local incident = newIncident({ side .. "@" .. side .. "#v", side .. "@" .. side .. "##" })
		still(incident:getVillains()[1])
		local first, second = incident:getHeroes()[1], incident:getHeroes()[2]
		-- Both walk to the same end, leaving the other seen longest ago
		for _, x in ipairs({ 1, 51, 26 }) do
			incident:setActionPriority(first, "explore", nil)
			incident:setActionPriority(second, "explore", nil)
			incident:toggleSelectAll()
			incident:orderMove(Vec2.new(x, 1))
			incident:clearSelection()
			run(incident, 20)
		end
		assert.is_false(incident:getVisibility():isInSight(1, 1))
		assert.is_false(incident:getVisibility():isInSight(51, 1))

		incident:setActionPriority(first, "explore", 4)
		incident:setActionPriority(second, "explore", 4)
		run(incident, 2)

		local firstX = first:getPosition():xy()
		local secondX = second:getPosition():xy()
		assert.is_true((firstX - 26) * (secondX - 26) < 0)
	end)
end)
