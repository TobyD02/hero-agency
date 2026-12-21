local Random = require("core.random")

---@param seed integer
---@param count integer
---@return integer[]
local function draw(seed, count)
	local random, drawn = Random.new(seed), {}
	for index = 1, count do
		drawn[index] = random:integer(1, 1000000)
	end
	return drawn
end

describe("Random", function()
	it("gives the same numbers for the same seed, and others for another", function()
		assert.are.same(draw(42, 20), draw(42, 20))
		assert.are_not.same(draw(42, 20), draw(43, 20))
	end)

	it("follows the minimal standard sequence", function()
		-- The 10000th state from a seed of 1, as published for a multiplier of 48271
		local random = Random.new(1)
		for _ = 1, 9999 do
			random:integer(0, 1)
		end

		assert.are.equal(399268536, random:integer(0, Random.largestSeed - 1))
	end)

	it("covers the whole range and no more", function()
		local random, seen = Random.new(7), {}
		for _ = 1, 1000 do
			seen[random:integer(3, 6)] = true
		end

		assert.are.same({ [3] = true, [4] = true, [5] = true, [6] = true }, seen)
	end)

	it("takes a seed of 0 or one past the largest", function()
		for _, seed in ipairs({ 0, Random.largestSeed + 1, -5 }) do
			local number = Random.new(seed):integer(1, 6)
			assert.is_true(number >= 1 and number <= 6)
		end
	end)

	it("derives a different seed for each ID, the same every time", function()
		local seen = {}
		for id = 1, 100 do
			local derived = Random.derive(42, id)
			assert.are.equal(derived, Random.derive(42, id))
			assert.is_nil(seen[derived])
			seen[derived] = true
		end

		assert.are_not.equal(Random.derive(42, 1), Random.derive(43, 1))
	end)
end)

describe("Random state", function()
	it("carries on from the same place when made from its state", function()
		local random = Random.new(42)
		random:integer(1, 100)

		local resumed = Random.new(random:getState())

		for _ = 1, 10 do
			assert.are.equal(random:integer(1, 1000), resumed:integer(1, 1000))
		end
	end)
end)
