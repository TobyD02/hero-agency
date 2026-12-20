local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local warehouse = require("game.incident.layouts.warehouse")
local Pathfinding = require("core.math.pathfinding")
local Vec2 = require("core.math.vec2")

describe("Incident", function()
	local incident, first, second

	before_each(function()
		incident = Incident.new(Layout.new({ "@.....", "......", "@....#" }))
		first, second = incident:getHeroes()[1], incident:getHeroes()[2]
	end)

	it("moves only the selected hero, a few tiles each second", function()
		incident:select(second)
		assert.is_true(incident:orderMove(Vec2.new(5, 3)))

		incident:update(0.5)

		assert.are.same(Vec2.new(3.5, 3), second:getPosition())
		assert.are.same(Vec2.new(1, 1), first:getPosition())

		incident:update(10)

		assert.are.same(Vec2.new(5, 3), second:getPosition())
	end)

	it("stands still while paused, but takes orders", function()
		incident:togglePause()
		assert.is_true(incident:orderMove(Vec2.new(6, 1)))

		incident:update(1)

		assert.are.same(Vec2.new(1, 1), first:getPosition())
	end)

	it("moves at a quarter speed while slowed", function()
		incident:toggleSlow()
		incident:orderMove(Vec2.new(6, 1))

		incident:update(0.4)

		assert.are.same(Vec2.new(1.5, 1), first:getPosition())
	end)

	it("finishes the step under way before taking a new route", function()
		incident:orderMove(Vec2.new(6, 1))
		incident:update(0.1)

		incident:orderMove(Vec2.new(1, 1))

		assert.are.same({ Vec2.new(2, 1), Vec2.new(1, 1) }, first:getPath())
	end)

	it("refuses walls and tiles another hero is bound for", function()
		assert.is_false(incident:orderMove(Vec2.new(6, 3)))
		assert.is_false(incident:orderMove(Vec2.new(1, 3)))
		assert.are.same({}, first:getPath())
	end)

	it("finds the hero under a point", function()
		assert.are.equal(second, incident:heroAt(1.4, 2.6))
		assert.is_nil(incident:heroAt(3, 2))
	end)
end)

describe("Warehouse layout", function()
	it("has heroes who can reach every floor tile", function()
		local layout = Layout.new(warehouse)
		local width, height = layout:getSize()
		---@param x number
		---@param y number
		---@return boolean
		local function isWalkable(x, y)
			return layout:isWalkable(x, y)
		end

		assert.is_true(#layout:getStarts() > 0)
		for y = 1, height do
			for x = 1, width do
				if isWalkable(x, y) then
					assert.is_not_nil(Pathfinding.find(layout:getStarts()[1], Vec2.new(x, y), isWalkable))
				end
			end
		end
	end)
end)
