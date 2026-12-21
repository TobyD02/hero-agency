local GameLog = require("game.incident.game_log")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")
local testHeroes = require("spec.heroes")

describe("GameLog", function()
	local hero, villain, log

	before_each(function()
		hero = Unit.new(Vec2.new(1, 1), testHeroes.profile(), nil, "Toby")
		villain = Unit.new(Vec2.new(2, 1), testHeroes.profile(), nil, "villain 3")
		log = GameLog.new()
	end)

	---@param kind string
	---@param amount number
	---@param target Unit?
	---@return CombatEvent
	local function event(kind, amount, target)
		return { kind = kind, by = hero, target = target or villain, ability = "Punch", amount = amount }
	end

	it("says who did what to whom and how much", function()
		log:update(0, { event("hit", 12), event("miss", 0), event("blocked", 0) })

		assert.are.same({
			"Toby used Punch on Villain 3 for 12",
			"Toby used Punch on Villain 3 and missed",
			"Toby used Punch on Villain 3, who blocked it",
		}, log:getLines())
	end)

	it("says when a hit takes the target down", function()
		villain:takeDamage(1000)
		log:update(0, { event("hit", 4) })

		assert.are.same({ "Toby used Punch on Villain 3 for 4 (down)" }, log:getLines())
	end)

	it("counts up one line while a heal goes on", function()
		log:update(0, { event("heal", 0.4, hero) })
		log:update(0.5, { event("heal", 2, hero) })

		assert.are.same({ "Toby used Punch on themselves for 2" }, log:getLines())
	end)

	it("starts a new line for a heal after a break", function()
		log:update(0, { event("heal", 3) })
		log:update(2, { event("heal", 3) })

		assert.are.equal(2, #log:getLines())
	end)

	it("keeps only the newest lines", function()
		for amount = 1, 20 do
			log:update(0, { event("hit", amount) })
		end

		local lines = log:getLines()
		assert.are.equal(8, #lines)
		assert.are.equal("Toby used Punch on Villain 3 for 20", lines[8])
	end)
end)
