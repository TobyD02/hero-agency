local Targeting = require("game.incident.targeting")
local Navigator = require("game.incident.navigator")
local Occupancy = require("game.incident.occupancy")
local Visibility = require("game.incident.visibility")
local Layout = require("game.incident.layout")
local Unit = require("game.incident.unit")
local characters = require("game.config.characters")
local testHeroes = require("spec.heroes")
local Vec2 = require("core.math.vec2")

describe("Targeting", function()
	local targeting, villain, near, far

	before_each(function()
		local layout = Layout.new({ "@.........." })
		villain = Unit.new(Vec2.new(6, 1), characters.villains.thug)
		near = Unit.new(Vec2.new(4, 1), testHeroes.profile())
		far = Unit.new(Vec2.new(9, 1), testHeroes.profile())
		local visibility = Visibility.new(layout)
		visibility:reveal({ near })
		local navigator = Navigator.new(layout, Occupancy.new({ near, far }, { villain }, {}))
		targeting = Targeting.new(navigator, visibility)
	end)

	it("takes the nearer of two who are alike", function()
		assert.are.equal(near, targeting:choose(villain, { far, near }))
	end)

	it("walks further for one who is badly hurt", function()
		far:takeDamage(far:getMaxHealth() * 0.8)

		assert.are.equal(far, targeting:choose(villain, { near, far }))
	end)

	it("walks further for one who is healing", function()
		far:setDoing("heal")

		assert.are.equal(far, targeting:choose(villain, { near, far }))
	end)

	it("stays on one until another looks much better", function()
		targeting:choose(villain, { near, far })
		far:takeDamage(far:getMaxHealth() * 0.4)

		assert.are.equal(near, targeting:choose(villain, { near, far }))
	end)

	it("takes a hero's nearest, hurt or not", function()
		local hero = Unit.new(Vec2.new(6, 1), testHeroes.profile())
		far:takeDamage(far:getMaxHealth() * 0.8)

		assert.are.equal(near, targeting:choose(hero, { far, near }))
	end)

	it("finds nobody out of sight", function()
		villain = Unit.new(Vec2.new(1, 1), characters.villains.thug)
		far:takeDamage(far:getMaxHealth() * 0.9)

		assert.is_nil(targeting:choose(villain, { far }))
	end)
end)
