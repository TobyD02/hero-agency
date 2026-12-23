local FreeTiles = require("game.incident.free_tiles")
local Layout = require("game.incident.layout")
local Navigator = require("game.incident.navigator")
local Obeying = require("game.incident.obeying")
local Occupancy = require("game.incident.occupancy")
local Orders = require("game.incident.orders")
local Pursuit = require("game.incident.pursuit")
local Selection = require("game.incident.selection")
local testHeroes = require("spec.heroes")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")

describe("Orders with a villain about", function()
	local hero, villain, inSight, orders

	before_each(function()
		local layout = Layout.new({ "......" })
		hero = Unit.new(Vec2.new(1, 1), testHeroes.profile())
		villain = Unit.new(Vec2.new(5, 1), testHeroes.villain("dps"))
		inSight = false

		-- The whole floor is discovered, and the villain is in sight only when the test says
		local visibility = {
			isDiscovered = function()
				return true
			end,
			sees = function()
				return inSight
			end,
			isShown = function(_, unit)
				return unit == hero or inSight
			end,
		}
		local selection = Selection.new({ hero })
		selection:select(hero)
		local occupancy = Occupancy.new({ hero }, { villain }, {})
		local freeTiles = FreeTiles.new(layout, occupancy, visibility --[[@as Visibility]])
		local navigator = Navigator.new(layout, occupancy, visibility --[[@as Visibility]])
		local obeying = Obeying.new(freeTiles, navigator, Pursuit.new(navigator, occupancy))
		orders = Orders.new(freeTiles, obeying, selection, visibility --[[@as Visibility]])
	end)

	it("refuses a tile taken by one in sight", function()
		inSight = true

		assert.is_false(orders:move(Vec2.new(5, 1)))
	end)

	it("takes an order to where an unseen one stands, so as not to give them away", function()
		assert.is_true(orders:move(Vec2.new(5, 1)))
		assert.are.same(Vec2.new(5, 1), hero:getDestination())
	end)

	it("stops short once the one there is seen", function()
		orders:move(Vec2.new(5, 1))
		orders:giveWay({ hero }, { villain })
		assert.are.same(Vec2.new(5, 1), hero:getDestination())

		inSight = true
		orders:giveWay({ hero }, { villain })

		assert.are.same(Vec2.new(4, 1), hero:getDestination())
	end)
end)
