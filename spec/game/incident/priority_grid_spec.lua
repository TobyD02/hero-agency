local Controls = require("game.incident.controls")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local PriorityGrid = require("game.incident.priority_grid")
local testHeroes = require("spec.heroes")

local WIDTH, HEIGHT = 1280, 720
local ATTACK_COLUMN = 5

---@param bounds Rect
---@return number
---@return number
local function inside(bounds)
	local x, y = bounds:getValues()
	return x + 1, y + 1
end

describe("PriorityGrid", function()
	it("goes from off through 1 to 4 and back, either way", function()
		assert.are.equal(1, PriorityGrid.next(nil))
		assert.are.equal(3, PriorityGrid.next(2))
		assert.is_nil(PriorityGrid.next(4))
		assert.are.equal(4, PriorityGrid.next(nil, true))
		assert.are.equal(1, PriorityGrid.next(2, true))
		assert.is_nil(PriorityGrid.next(1, true))
	end)

	it("finds the hero's row and the action under a point", function()
		local grid = PriorityGrid.new(WIDTH, HEIGHT, 2)

		assert.are.same({ row = 2, action = "attack" }, grid:cellAt(inside(grid:cellBounds(2, ATTACK_COLUMN))))
		assert.is_nil(grid:cellAt(10, 10))
		assert.is_false(grid:covers(10, 10))
	end)
end)

describe("Controls with the priority grid", function()
	local incident, controls

	before_each(function()
		local squad = testHeroes.squad(2)
		incident = Incident.new(Layout.new({ "@@" }), squad, "combat")
		controls = Controls.new(incident, WIDTH, HEIGHT, {}, squad:getMembers())
	end)

	--- The attack cell of the second hero
	---@return number
	---@return number
	local function cell()
		return inside(PriorityGrid.new(WIDTH, HEIGHT, 2):cellBounds(2, ATTACK_COLUMN))
	end

	it("stops time while the grid is open", function()
		controls:toggleGrid()
		assert.is_true(incident:getClock():isPaused())

		controls:toggleGrid()
		assert.is_false(incident:getClock():isPaused())
	end)

	it("leaves a paused incident paused", function()
		incident:getClock():togglePause()

		controls:toggleGrid()
		controls:toggleGrid()

		assert.is_true(incident:getClock():isPaused())
	end)

	it("leaves pause as the player set it with the grid open", function()
		controls:toggleGrid()
		incident:getClock():togglePause()
		incident:getClock():togglePause()

		controls:toggleGrid()

		assert.is_true(incident:getClock():isPaused())
	end)

	it("changes a hero's priority by a click, only while open", function()
		local tactics = incident:getHeroes()[2]:getTactics()
		assert.is_false(controls:click(cell()))

		controls:toggleGrid()
		assert.is_true(controls:click(cell()))
		assert.are.equal(3, tactics:get("attack"))

		local x, y = cell()
		controls:click(x, y, true)
		assert.are.equal(2, tactics:get("attack"))
	end)

	it("stays open through a resize", function()
		controls:toggleGrid()

		controls:resize(800, 600)

		assert.is_true(controls:isGridOpen())
	end)
end)
