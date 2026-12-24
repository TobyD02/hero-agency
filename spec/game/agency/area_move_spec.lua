local AreaMove = require("game.agency.area_move")

local areas = {
	{ width = 800, height = 400 },
	{ width = 800, height = 400, previous = { x = 300, y = 100, width = 200, height = 100 } },
	{ width = 800, height = 400, previous = { x = 0, y = 200, width = 400, height = 200 } },
}

---@param x number
---@param y number
---@param from integer?
---@param to integer
---@return number[]
local function move(x, y, from, to)
	return { AreaMove.move(areas, x, y, from, to) }
end

describe("AreaMove", function()
	it("keeps a spot in the same place on a bigger map", function()
		assert.are.same({ 300, 100 }, move(0, 0, 1, 2))
		assert.are.same({ 400, 150 }, move(400, 200, 1, 2))
		assert.are.same({ 500, 200 }, move(800, 400, 1, 2))
	end)

	it("goes through each size between", function()
		assert.are.same({ 200, 275 }, move(400, 200, 1, 3))
		assert.are.same({ 200, 300 }, move(400, 200, 2, 3))
	end)

	it("leaves a spot already on the map of the size", function()
		assert.are.same({ 12, 34 }, move(12, 34, 2, 2))
	end)

	it("fits a spot from the old map, which was taller, onto the neighbourhood's", function()
		assert.are.same({ 400, 200 }, move(400, 300, nil, 1))
		assert.are.same({ 400, 150 }, move(400, 300, nil, 2))
	end)
end)
