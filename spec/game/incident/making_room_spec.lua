local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local MakingRoom = require("game.incident.making_room")
local Navigator = require("game.incident.navigator")
local Occupancy = require("game.incident.occupancy")
local Threats = require("game.incident.threats")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")
local Vision = require("game.incident.vision")
local Visibility = require("game.incident.visibility")
local testHeroes = require("spec.heroes")

testHeroes.plainVillains()

local TICK = 0.05

describe("MakingRoom", function()
	local navigator, room, threats, heroes, villains

	--- Heroes, and villains if any, standing on a map
	---@param rows string[]
	---@param heroTiles Vec2[]
	---@param villainTiles Vec2[]?
	local function setUp(rows, heroTiles, villainTiles)
		local layout = Layout.new(rows)
		heroes, villains = {}, {}
		for _, tile in ipairs(heroTiles) do
			table.insert(heroes, Unit.new(tile, testHeroes.profile()))
		end
		for _, tile in ipairs(villainTiles or {}) do
			table.insert(villains, Unit.new(tile, testHeroes.villain("dps")))
		end
		local visibility = Visibility.new(layout, Vision.new(layout, 20), heroes)
		visibility:update()
		local occupancy = Occupancy.new(heroes, villains, {})
		navigator = Navigator.new(layout, occupancy, visibility)
		threats = Threats.new()
		room = MakingRoom.new(navigator, occupancy, threats)
	end

	--- Has one unit go for another, as an action would, until it is in reach or time is up
	---@param walker Unit
	---@param target Unit
	---@param doing ActionId
	---@param ticks integer?
	local function walk(walker, target, doing, ticks)
		for _ = 1, ticks or 100 do
			walker:setDoing(doing)
			if not walker:getPath()[1] and not navigator:inReach(walker, target) then
				navigator:stepTowards(walker, target)
			end
			room:make(TICK)
			for _, units in ipairs({ heroes, villains }) do
				for _, unit in ipairs(units) do
					unit:update(TICK)
				end
			end
		end
	end

	--- A passage with one place beside its far end, and a space to step into part way
	local PASSAGE = {
		"#########",
		"#.......#",
		"###.#####",
		"#########",
	}

	local walker, idle, patient

	local function passage()
		setUp(PASSAGE, { Vec2.new(2, 2), Vec2.new(7, 2), Vec2.new(8, 2) })
		walker, idle, patient = heroes[1], heroes[2], heroes[3]
		patient:setDoing("attack")
	end

	it("has one with nothing to do step aside for a friend who needs its tile", function()
		passage()

		walk(walker, patient, "heal")

		assert.is_true(navigator:inReach(walker, patient))
		assert.are_not.same(Vec2.new(7, 2), idle:getPosition())
	end)

	it("moves nobody for one who has nothing to do either", function()
		passage()

		for _ = 1, 100 do
			walker:setDoing(nil)
			if not walker:getPath()[1] then
				navigator:stepTowards(walker, patient)
			end
			room:make(TICK)
			walker:update(TICK)
		end

		assert.are.same(Vec2.new(7, 2), idle:getPosition())
	end)

	---@type table<string, fun()>
	local kept = {
		attacking = function()
			idle:setDoing("attack")
		end,
		blocking = function()
			idle:setDoing("block")
		end,
		saving = function()
			idle:setDoing("save")
		end,
		["not on auto"] = function()
			idle:setAuto(false)
		end,
		["under an order"] = function()
			idle:getInstructions():replace({ kind = "treat", friend = idle })
		end,
		fleeing = function()
			threats:strike(idle, patient)
			threats:respond(idle, "flee")
		end,
		["being treated"] = function()
			patient:setDoing("heal")
			patient:setPatient(idle)
		end,
	}
	for name, keep in pairs(kept) do
		it("leaves one who is " .. name, function()
			passage()
			keep()

			walk(walker, patient, "revive")

			assert.are.same(Vec2.new(7, 2), idle:getPosition())
		end)
	end

	it("moves nobody for an enemy", function()
		setUp(PASSAGE, { Vec2.new(7, 2), Vec2.new(8, 2) }, { Vec2.new(2, 2) })

		walk(villains[1], heroes[2], "attack")

		assert.are.same(Vec2.new(7, 2), heroes[1]:getPosition())
	end)

	it("swaps one with no place beside its target with a friend there who is not fighting", function()
		setUp(PASSAGE, { Vec2.new(5, 2), Vec2.new(7, 2) }, { Vec2.new(8, 2) })

		walk(heroes[1], villains[1], "attack")

		assert.are.same(Vec2.new(7, 2), heroes[1]:getPosition())
		-- Where the other had got to when it could go no further
		assert.are.same(Vec2.new(6, 2), heroes[2]:getPosition())
	end)

	it("does not swap them back at once", function()
		setUp(PASSAGE, { Vec2.new(6, 2), Vec2.new(7, 2) }, { Vec2.new(8, 2) })
		walk(heroes[1], villains[1], "attack")

		walk(heroes[2], villains[1], "attack", 20)

		assert.are.same(Vec2.new(7, 2), heroes[1]:getPosition())
		assert.are.same(Vec2.new(6, 2), heroes[2]:getPosition())
	end)

	it("gets an attacker through an incident past a friend who is in the only place to hit from", function()
		for _, doorway in ipairs({ 1, 2 }) do
			local rows = {
				"@.....#...",
				"@.....#...",
				doorway == 2 and "..........." or "......#....",
				".........v",
				"......#...",
			}
			for index, row in ipairs(rows) do
				rows[index] = row:sub(1, 10)
			end
			local incident = Incident.new(Layout.new(rows), testHeroes.squad(2), "combat", nil, testHeroes.noLuck)
			local attacker, bystander = incident:getHeroes()[1], incident:getHeroes()[2]
			testHeroes.set({ attacker }, "fight")
			testHeroes.set({ bystander }, "healer")
			local villain = incident:getVillains()[1]
			local health = villain:getHealth()

			-- The villain patrols at random, so it may be a while before it is seen
			local ticks = 0
			while villain:getHealth() == health and ticks < 1200 do
				incident:update(TICK)
				ticks = ticks + 1
			end

			assert.is_true(villain:getHealth() < health)
		end
	end)
end)
