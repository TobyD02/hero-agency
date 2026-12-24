local config = require("game.config.incident")
local ExploringParty = require("game.incident.exploring_party")
local HeroStatus = require("game.incident.hero_status")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local testHeroes = require("spec.heroes")
local Squad = require("game.squad")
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
end)

describe("Exploring together", function()
	local FIGHTER = { "basic_strike", "punch", "jab", "first_aid" }
	local HEALER = { "basic_strike", "first_aid", "field_medicine", "inspire" }
	local CORRIDOR = string.rep(".", 50)

	--- A healer in front, with a fighter behind
	---@param rows string[]
	---@return Incident
	---@return Unit healer
	---@return Unit fighter
	local function pair(rows)
		local squad = Squad.new({ testHeroes.profile(nil, FIGHTER), testHeroes.profile(nil, HEALER) })
		local incident = Incident.new(Layout.new(rows), squad, "combat", nil, noLuck)
		local fighter, healer = incident:getHeroes()[1], incident:getHeroes()[2]
		assert.are.equal("healer", healer:getAttributes():getCharacter().role)
		return incident, healer, fighter
	end

	---@param unit Unit
	---@return number
	local function column(unit)
		local x = unit:getPosition():xy()
		return x
	end

	it("has the healer go behind, near the one who leads", function()
		local incident, healer, fighter = pair({ "@@" .. CORRIDOR, ".." .. CORRIDOR })

		run(incident, 4)
		for _ = 1, 40 do
			run(incident, 0.1)
			assert.is_true(column(healer) < column(fighter))
			assert.is_true(column(fighter) - column(healer) <= 7)
		end

		assert.is_true(column(fighter) > 10)
		assert.are.equal("Exploring", HeroStatus.describeMode(healer))
	end)

	it("does not have the leader wait for one who is in reach, and so staying put", function()
		for _, role in ipairs({ "scout", "tank", "dps", "healer" }) do
			local first, second = testHeroes.profile(), testHeroes.profile()
			first.role, second.role = role, role
			local incident = Incident.new(Layout.new({ "@@.......v" }), Squad.new({ first, second }), "combat", nil, noLuck)
			local heroes = incident:getHeroes()
			local apart = config.exploreReach[role]
			local navigator = {
				walkingDistance = function(_, _, _, limit)
					return apart <= limit and apart or nil
				end,
				routeTo = function()
					return {}
				end,
			}
			local party = ExploringParty.new(navigator --[[@as Navigator]], incident:getGroups())

			assert.is_true(party:isInReach(heroes[2], heroes[1], false))
			assert.is_false(party:isStrungOut(heroes[1], heroes))
		end
	end)

	it("goes by the leader chosen for the group", function()
		local incident, healer, fighter = pair({ "@@" .. CORRIDOR, ".." .. CORRIDOR })
		incident:getGroups():toggleLeader(healer)

		run(incident, 6)

		assert.is_true(column(healer) > column(fighter))
	end)

	it("has the leader wait for one who has fallen behind", function()
		local incident, healer, fighter = pair({ "@@" .. CORRIDOR, ".." .. CORRIDOR })
		local update = healer.update
		healer.update = function() end

		run(incident, 10)
		local waitedAt = column(fighter)
		assert.is_true(waitedAt < 14)

		healer.update = update
		run(incident, 4)
		assert.is_true(column(fighter) > waitedAt + 3)
	end)

	it("does not have the leader wait for the end of a queue that cannot close up", function()
		-- The way to the leader is over the others, so nobody can step nearer
		local rows = { "@@@@#", "###@#", "###@#", "###@.", "###.@" }
		for index, row in ipairs(rows) do
			rows[index] = row .. string.rep(index == 5 and "." or "#", 40)
		end
		local profiles = {}
		for index = 1, 8 do
			profiles[index] = testHeroes.profile(nil, index == 8 and FIGHTER or HEALER)
		end
		local incident = Incident.new(Layout.new(rows), Squad.new(profiles), "combat", nil, noLuck)

		run(incident, 10)

		assert.is_true(column(incident:getHeroes()[8]) > 15)
	end)

	it("has others go their own way within reach of the leader", function()
		-- A side passage near the start, which the leader goes past
		local rows = { "@@" .. CORRIDOR, "##.#" .. string.rep("#", 48), "##.#" .. string.rep("#", 48) }
		table.insert(rows, "##......" .. string.rep("#", 44))
		local squad = Squad.new({ testHeroes.profile(nil, FIGHTER), testHeroes.profile(nil, FIGHTER) })
		local incident = Incident.new(Layout.new(rows), squad, "combat", nil, noLuck)
		local first, second = incident:getHeroes()[1], incident:getHeroes()[2]

		local apart, side = 0, false
		for _ = 1, 100 do
			run(incident, 0.1)
			local _, firstY = first:getPosition():xy()
			local _, secondY = second:getPosition():xy()
			side = side or (firstY > 1.5) ~= (secondY > 1.5)
			apart = math.max(apart, math.abs(column(first) - column(second)))
		end

		assert.is_true(side)
		assert.is_true(apart <= 10)
	end)

	it("brings one back round a wall to the leader", function()
		-- Close in a straight line, and a long walk away
		local wall = string.rep("#", 20)
		local rows = { "@" .. string.rep(".", 60), wall .. "." .. string.rep("#", 40), "@" .. string.rep(".", 20) .. string.rep("#", 40) }
		local incident, healer, fighter = pair(rows)

		run(incident, 25)

		assert.is_true(column(fighter) > 25)
		assert.is_true(column(healer) > 20)
	end)

	it("leaves out one with Auto off, who is not waited for", function()
		local incident, healer, fighter = pair({ "@@" .. CORRIDOR, ".." .. CORRIDOR })
		incident:toggleAuto(healer)

		run(incident, 8)

		assert.are.equal(2, column(healer))
		assert.is_true(column(fighter) > 15)
	end)

	it("has each find their own way where there is none between them", function()
		local incident, healer, fighter = pair({ "@" .. CORRIDOR, string.rep("#", 51), "@" .. CORRIDOR })

		run(incident, 5)

		assert.is_true(column(healer) > 5)
		assert.is_true(column(fighter) > 5)
	end)
end)
