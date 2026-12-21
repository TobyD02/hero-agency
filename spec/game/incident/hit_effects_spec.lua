local HitEffects = require("game.incident.hit_effects")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")
local testHeroes = require("spec.heroes")

describe("HitEffects", function()
	local hero, effects

	before_each(function()
		hero = Unit.new(Vec2.new(1, 1), testHeroes.profile())
		effects = HitEffects.new()
	end)

	---@param kind string
	---@return CombatEvent
	local function event(kind)
		return { kind = kind, by = hero, target = hero, ability = "Punch", amount = 12 }
	end

	it("floats the damage or why there was none", function()
		effects:update(0, { event("hit"), event("miss"), event("blocked") })

		local texts = {}
		for index, floating in ipairs(effects:getFloating()) do
			texts[index] = floating.text
		end
		assert.are.same({ "12", "miss", "blocked" }, texts)
	end)

	it("flashes a heal without words, and clears everything in time", function()
		effects:update(0, { event("heal") })
		assert.is_not_nil(effects:getTint(hero))
		assert.are.same({}, effects:getFloating())

		effects:update(0, { event("hit") })
		effects:update(5, {})
		assert.is_nil(effects:getTint(hero))
		assert.are.same({}, effects:getFloating())
	end)
end)
