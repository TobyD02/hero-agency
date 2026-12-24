local HeroStatus = require("game.incident.hero_status")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local testHeroes = require("spec.heroes")
local Vec2 = require("core.math.vec2")

testHeroes.plainVillains()

-- A wall with a way round it at the bottom
local ROWS = {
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

--- Puts a unit on a tile, as if it had got there
---@param unit Unit
---@param x number
---@param y number
local function place(unit, x, y)
	local fromX, fromY = unit:getPosition():xy()
	unit:getPosition():move(x - fromX, y - fromY)
end

describe("Pursuit", function()
	local incident, hero, villain

	before_each(function()
		local rows = { "@..v#.....", ROWS[2], ROWS[3], ROWS[4] }
		incident = Incident.new(Layout.new(rows), testHeroes.squad(1), "combat", nil, noLuck)
		testHeroes.set(incident:getHeroes(), "fight")
		hero, villain = incident:getHeroes()[1], incident:getVillains()[1]
		-- Neither moves it nor lets it fight back, so that only the hero acts
		villain:getTactics():setAll({})
		villain:getPatrol():finish(villain)
		villain.update = function() end
	end)

	---@return string x The tile the hero is on
	local function at()
		local x, y = hero:getPosition():xy()
		return x .. "," .. y
	end

	--- The villain slips round the wall, out of sight
	local function slipAway()
		incident:update(0.05)
		place(villain, 10, 1)
		incident:update(0.05)
	end

	it("goes to where an enemy was last seen, then gives up", function()
		slipAway()
		assert.are.equal("Looking for " .. villain:getName(), HeroStatus.describeMode(hero))

		run(incident, 5)

		assert.are.equal("4,1", at())
		assert.are.equal("Waiting", HeroStatus.describeMode(hero))
		assert.is_nil(hero:getChase():getQuarry())
		assert.is_nil(hero:getChase():lastSeen(villain))
	end)

	it("sees to an attack order the same way, after which it is over", function()
		incident:orderAttack(villain)
		slipAway()
		assert.are.equal(villain, hero:getOrderedTarget())

		run(incident, 5)

		assert.are.equal("4,1", at())
		assert.is_nil(hero:getOrderedTarget())
	end)

	it("takes up the chase again on seeing them", function()
		slipAway()
		place(villain, 1, 4)
		run(incident, 5)

		assert.is_true(villain:getHealth() < villain:getMaxHealth())
		assert.is_nil(hero:getChase():getSought())
	end)

	it("forgets a defeated enemy", function()
		slipAway()
		villain:takeDamage(villain:getMaxHealth())
		run(incident, 0.5)

		assert.is_nil(hero:getChase():getQuarry())
		assert.is_nil(hero:getChase():lastSeen(villain))
	end)

	it("goes after nobody once ordered elsewhere", function()
		slipAway()
		incident:orderMove(Vec2.new(1, 3))
		run(incident, 5)

		assert.are.equal("1,3", at())
	end)

	it("does not chase with attack off", function()
		hero:setActionPriority("attack", nil)
		slipAway()
		run(incident, 3)

		assert.are.equal("1,1", at())
	end)
end)

describe("Team sight", function()
	it("is shared within a villain team and not with another", function()
		-- Rooms are 18 tiles wide. The villain at 12 is out of range, but has a team mate who is not.
		local rows = { "@..v.......v........................", "...................v................" }
		local layout = Layout.new(rows, { ["1,1"] = 1, ["2,1"] = 2 })
		local incident = Incident.new(layout, testHeroes.squad(1), "combat", nil, noLuck)
		local hero = incident:getHeroes()[1]
		local byPlace = {}
		for _, villain in ipairs(incident:getVillains()) do
			local x = villain:getPosition():xy()
			byPlace[x] = villain
		end

		assert.is_true(byPlace[4]:getChase():sees(hero))
		assert.is_true(byPlace[12]:getChase():sees(hero))
		assert.is_false(byPlace[20]:getChase():sees(hero))
	end)
end)

describe("A boss with nobody to chase", function()
	it("goes back to where it started", function()
		-- The wall keeps the hero and the boss out of each other's sight
		local layout = Layout.new({ "@#....B", ".#.....", ".#....." })
		local incident = Incident.new(layout, testHeroes.squad(1), "boss", nil, noLuck)
		local boss = assert(incident:getBoss())
		place(boss, 3, 3)

		run(incident, 20)

		assert.are.same(Vec2.new(7, 1), boss:getPosition())
	end)
end)
