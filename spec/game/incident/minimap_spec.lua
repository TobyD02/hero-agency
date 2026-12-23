local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local Minimap = require("game.incident.minimap")
local testHeroes = require("spec.heroes")

testHeroes.plainVillains()

---@param rows string[]
---@return Incident
local function newIncident(rows)
	local layout = Layout.new(rows)
	return Incident.new(layout, testHeroes.squad(#layout:getStarts()), "combat", nil, testHeroes.noLuck)
end

--- A wall across the middle hides the far end
local ROWS = { "@...#....v", "....#.....", "....#....." }

---@param incident Incident
---@param kind MinimapMarkKind
---@return MinimapMark[]
local function marksOf(incident, kind)
	local found = {}
	for _, mark in ipairs(Minimap.new(incident):getMarks()) do
		if mark.kind == kind then
			table.insert(found, mark)
		end
	end

	return found
end

describe("Minimap", function()
	local left, top, width, height = Minimap.getBounds():getValues()
	local middleX, middleY = left + width / 2, top + height / 2

	it("holds what is discovered, scaled to fit and centred, whatever more there is", function()
		local incident = newIncident(ROWS)
		local minimap = Minimap.new(incident)

		-- The room before the wall and the wall itself
		local tiles = 0
		for _, run in ipairs(minimap:getRuns()) do
			assert.is_true(run.x + run.length - 1 <= 5)
			tiles = tiles + run.length
		end
		assert.are.equal(15, tiles)
		assert.are.same({ middleX, middleY }, { minimap:toBox(3, 2) })
		-- Five tiles by three: the width is what limits it
		assert.are.equal((width - 8) / 5, minimap:getScale())
	end)

	it("splits a row into floor and wall", function()
		local runs = Minimap.new(newIncident(ROWS)):getRuns()

		assert.are.same({ x = 1, y = 1, length = 4, wall = false, lit = true }, runs[1])
		assert.are.same({ x = 5, y = 1, length = 1, wall = true, lit = true }, runs[2])
	end)

	it("turns a point back into tiles, keeping one outside the box on its edge", function()
		local minimap = Minimap.new(newIncident(ROWS))

		local x, y = minimap:toTiles(minimap:toBox(2, 3))
		assert.is_true(math.abs(x - 2) < 1e-9 and math.abs(y - 3) < 1e-9)

		assert.are.same({ minimap:toTiles(left, top) }, { minimap:toTiles(left - 50, top - 50) })
	end)

	it("covers its box alone", function()
		local minimap = Minimap.new(newIncident(ROWS))

		assert.is_true(minimap:covers(left, top))
		assert.is_false(minimap:covers(left + width + 1, top))
	end)

	it("cuts the camera's outline off at its edges", function()
		local minimap = Minimap.new(newIncident(ROWS))

		assert.are.same({ left, top, width, height }, { minimap:getOutline(-100, -100, 100, 100):getValues() })
	end)

	it("marks heroes, but not villains out of sight", function()
		local incident = newIncident(ROWS)

		assert.are.same({ { kind = "hero", x = 1, y = 1, selected = true, down = false } }, marksOf(incident, "hero"))
		assert.are.same({}, marksOf(incident, "villain"))
	end)

	it("marks a villain in sight until they are down", function()
		local incident = newIncident({ "@..v" })

		assert.are.equal(1, #marksOf(incident, "villain"))
		incident:getVillains()[1]:takeDamage(1000)
		assert.are.equal(0, #marksOf(incident, "villain"))
	end)

	it("marks a downed hero as down and not selected", function()
		local incident = newIncident({ "@..v" })
		incident:getHeroes()[1]:takeDamage(1000)

		local mark = marksOf(incident, "hero")[1]

		assert.is_true(mark.down)
		assert.is_false(mark.selected)
	end)

	it("works the tiles out again only when what is seen may have changed", function()
		-- A way round the wall, to be explored
		local incident = newIncident({ "@...#.....", "....#.....", ".........." })
		local minimap = Minimap.new(incident)
		local runs = minimap:getRuns()

		assert.are.equal(runs, minimap:getRuns())

		local hero = incident:getHeroes()[1]
		incident:setActionPriority(hero, "explore", 4)
		for _ = 1, 100 do
			incident:update(0.05)
		end

		assert.are_not.equal(runs, minimap:getRuns())
	end)
end)
