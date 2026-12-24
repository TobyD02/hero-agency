local Groups = require("game.incident.groups")
local GroupSight = require("game.incident.group_sight")
local Healing = require("game.incident.healing")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local Taunts = require("game.incident.taunts")
local testHeroes = require("spec.heroes")
local Threats = require("game.incident.threats")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")
local Vision = require("game.incident.vision")

---@param x number
---@param y number?
---@return Unit
local function heroAt(x, y)
	return Unit.new(Vec2.new(x, y or 1), testHeroes.profile())
end

---@param x number
---@param y number?
---@return Unit
local function villainAt(x, y)
	return Unit.new(Vec2.new(x, y or 1), testHeroes.villain("dps"))
end

---@param unit Unit
local function down(unit)
	unit:takeDamage(unit:getMaxHealth())
end

describe("What a group goes by", function()
	local heroes, groups, threats, taunts, sight, near, far

	before_each(function()
		-- Two heroes with a villain each, and a wall between the two pairs
		local layout = Layout.new({ "....#....." })
		heroes = { heroAt(1), heroAt(10) }
		near, far = villainAt(3), villainAt(8)
		groups = Groups.new(heroes)
		threats, taunts = Threats.new(), Taunts.new()
		sight = GroupSight.new(groups, Vision.new(layout, 10), threats, taunts)
		groups:move(heroes[2], 2)
	end)

	it("is only what someone up in the group has in line of sight", function()
		assert.are.same({ near }, sight:narrow(heroes[1], { near, far }))
		assert.are.same({ far }, sight:narrow(heroes[2], { near, far }))

		groups:move(heroes[2], 1)
		assert.are.same({ near, far }, sight:narrow(heroes[1], { near, far }))
		down(heroes[2])
		assert.are.same({ near }, sight:narrow(heroes[1], { near, far }))
	end)

	it("takes in whoever is attacking someone in the group", function()
		threats:strike(heroes[1], far)

		assert.are.same({ near, far }, sight:narrow(heroes[1], { near, far }))
		assert.are.same({ far }, sight:narrow(heroes[2], { near, far }))
	end)

	it("keeps to one already gone after, while the squad sees them", function()
		heroes[1]:getChase():after(far)

		assert.are.same({ near, far }, sight:narrow(heroes[1], { near, far }))
		assert.are.same({ near }, sight:narrow(heroes[1], { near }))
	end)

	it("takes in one ordered or taunting, and leaves a villain's alone", function()
		heroes[1]:getInstructions():add({ kind = "attack", target = far })
		taunts:apply(heroes[2], near, 5)

		assert.are.same({ near, far }, sight:narrow(heroes[1], { near, far }))
		assert.are.same({ near, far }, sight:narrow(heroes[2], { near, far }))
		assert.are.same(heroes, sight:narrow(near, heroes))
	end)
end)

describe("Healing across groups", function()
	local healer, mate, other, groups, heal, revive, walks

	before_each(function()
		healer, mate, other = heroAt(1), heroAt(2), heroAt(3)
		groups = Groups.new({ healer, mate, other })
		groups:move(other, 2)
		walks = { [healer] = 0, [mate] = 20, [other] = 8 }
		local navigator = {
			walkingDistance = function(_, _, friend, limit)
				return walks[friend] <= limit and walks[friend] or nil
			end,
			inReach = function()
				return false
			end,
		}
		---@type any
		local safeSide = {}
		heal = Healing.new(navigator --[[@as Navigator]], safeSide, false, groups)
		revive = Healing.new(navigator --[[@as Navigator]], safeSide, true, groups)
	end)

	it("puts the healer's own group first, however much worse off another is", function()
		mate:takeDamage(mate:getMaxHealth() * 0.4)
		other:takeDamage(other:getMaxHealth() * 0.9)

		assert.are.equal(mate, heal:choose(healer, { healer, mate, other }, {}))
		-- Also when already seeing to the other
		healer:setPatient(other)
		assert.are.equal(mate, heal:choose(healer, { healer, mate, other }, {}))
	end)

	it("goes to another group's only close by", function()
		down(other)
		local friend = heroAt(4)
		groups = Groups.new({ healer, other, friend })
		groups:move(other, 2)
		groups:move(friend, 2)
		walks[friend] = 30
		revive = Healing.new(revive._navigator, revive._safeSide, true, groups)

		assert.are.equal(other, revive:choose(healer, { healer, other, friend }, {}))
		walks[other] = 9
		assert.is_nil(revive:choose(healer, { healer, other, friend }, {}))
		-- With nobody of their group up, they are everyone's
		down(friend)
		walks[friend] = 40
		assert.are.equal(other, revive:choose(healer, { healer, other, friend }, {}))
	end)

	it("stays near one of its own group, or else anyone", function()
		assert.are.equal(mate, heal:nearestToFollow(healer, { healer, other, mate }))
		down(mate)
		assert.are.equal(other, heal:nearestToFollow(healer, { healer, other, mate }))
	end)
end)

describe("Groups exploring", function()
	it("has each led by its own, going different ways", function()
		local row = string.rep(".", 20) .. "@@" .. string.rep(".", 20)
		local incident = Incident.new(Layout.new({ row }), testHeroes.squad(2), "combat")
		local first, second = unpack(incident:getHeroes())
		for _, hero in ipairs({ first, second }) do
			hero:getTactics():setAll({ explore = 1 })
		end
		incident:getGroups():move(second, 2)

		for _ = 1, 40 do
			incident:update(0.05)
		end

		local apart = math.abs(first:getPosition():xy() - second:getPosition():xy())
		assert.is_true(apart > 5)
	end)
end)

describe("Going down mid-step", function()
	it("finishes the step, so that they lie where they can be got to", function()
		local hero = heroAt(1)
		hero:follow({ Vec2.new(2, 1), Vec2.new(3, 1) })
		hero:update(0.05)
		down(hero)

		for _ = 1, 40 do
			hero:update(0.05)
		end

		assert.are.equal(Vec2.new(2, 1), hero:getPosition())
	end)
end)
