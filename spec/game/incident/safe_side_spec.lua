local SafeSide = require("game.incident.safe_side")
local Navigator = require("game.incident.navigator")
local Occupancy = require("game.incident.occupancy")
local Layout = require("game.incident.layout")
local Unit = require("game.incident.unit")
local Visibility = require("game.incident.visibility")
local Vision = require("game.incident.vision")
local testHeroes = require("spec.heroes")
local Vec2 = require("core.math.vec2")

describe("SafeSide", function()
	---@param x number
	---@param y number
	---@return Unit
	local function hero(x, y)
		return Unit.new(Vec2.new(x, y), testHeroes.profile())
	end

	--- A friend in the middle of an open floor with a villain to their right
	---@param healer Unit
	---@return SafeSide
	---@return Unit friend
	---@return Unit[] enemies
	local function scene(healer)
		local layout = Layout.new({ "@......", ".......", ".......", ".......", "......." })
		local friend = hero(4, 3)
		local enemies = { Unit.new(Vec2.new(5, 3), testHeroes.villain("dps")) }
		local visibility = Visibility.new(layout, Vision.new(layout, 10), { healer, friend })
		local navigator = Navigator.new(layout, Occupancy.new({ healer, friend }, enemies, {}), visibility)
		return SafeSide.new(navigator), friend, enemies
	end

	--- Walks until there is no better place to be
	---@param healer Unit
	local function settle(healer)
		local side, friend, enemies = scene(healer)
		for _ = 1, 100 do
			side:approach(healer, friend, enemies)
			healer:update(0.05)
		end
	end

	it("walks round to the side away from the enemy", function()
		local healer = hero(7, 1)

		settle(healer)

		assert.are.equal(3, (healer:getPosition():xy()))
	end)

	it("moves round from beside the enemy", function()
		local healer = hero(5, 2)

		settle(healer)

		assert.are.equal(3, (healer:getPosition():xy()))
	end)

	it("stays put when already clear", function()
		local healer = hero(3, 3)
		local side, friend, enemies = scene(healer)

		assert.is_true(side:approach(healer, friend, enemies))
		assert.are.same({}, healer:getPath())
	end)
end)
