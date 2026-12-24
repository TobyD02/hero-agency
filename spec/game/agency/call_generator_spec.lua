local CallGenerator = require("game.agency.call_generator")
local config = require("game.config.agency")
local Random = require("core.random")

local area = {
	name = "Test",
	layers = {},
	width = 100,
	height = 100,
	land = { { { x = 0, y = 0 }, { x = 100, y = 0 }, { x = 100, y = 100 }, { x = 0, y = 100 } } },
}

local CALLS = 20000
--- How far a share may be from what the config says, as that many calls are still random
local SLACK = 1

---@param size integer
---@param chaos number
---@return CallGenerator
local function generator(size, chaos)
	return CallGenerator.new(config, Random.new(11):asFunction(), {
		area = function()
			return area
		end,
		chaos = function()
			return chaos
		end,
		callLastsPercent = function()
			return 100
		end,
		size = function()
			return size
		end,
	})
end

--- Of many calls, how many in 100 are of each difficulty, and are marked as beyond the agency
---@param size integer
---@param chaos number
---@return number[] shares
---@return number beyond
local function make(size, chaos)
	local calls = generator(size, chaos)
	local shares, beyond = { 0, 0, 0, 0, 0 }, 0
	for _ = 1, CALLS do
		local call = assert(calls:make(0))
		shares[call.difficulty] = shares[call.difficulty] + 100 / CALLS
		assert.are.equal(call.difficulty > size, call.beyond == true)
		beyond = beyond + (call.beyond and 100 / CALLS or 0)
	end

	return shares, beyond
end

describe("CallGenerator", function()
	it("makes calls of each difficulty as often as the size and the Chaos say", function()
		for size, shares in ipairs(config.sizes) do
			for chaos, weights in pairs({ [0] = shares.calm, [1] = shares.chaotic }) do
				local made, beyond = make(size, chaos)
				local over = 0
				for difficulty, weight in ipairs(weights) do
					assert.is_near(weight / 10, made[difficulty], SLACK)
					over = over + (difficulty > size and weight or 0)
				end
				assert.is_true(over <= 20)
				assert.is_true(beyond <= 2 + SLACK / 4)
				-- Mostly one step beyond
				if over > 0 then
					assert.is_true(weights[size + 1] > over / 2)
				end
			end
		end
	end)

	it("favours the harder of the calls up to the size with more Chaos", function()
		for size = 2, #config.sizes do
			local shares = config.sizes[size]
			assert.is_true(shares.chaotic[size] > shares.calm[size])
			assert.is_true(shares.chaotic[1] < shares.calm[1])
		end
	end)

	it("brings a call back one harder, but never beyond the size, and not one that was beyond", function()
		local comebackPercent = config.comebackPercent
		config.comebackPercent = 100
		finally(function()
			config.comebackPercent = comebackPercent
		end)
		local calls = generator(3, 0)
		---@param difficulty integer
		---@param beyond boolean?
		---@return integer?
		local function back(difficulty, beyond)
			---@diagnostic disable-next-line: missing-fields -- Only what a comeback reads
			local comeback = calls:comeback({ difficulty = difficulty, beyond = beyond, x = 1, y = 1 })
			return comeback and comeback.difficulty
		end

		assert.are.equal(2, back(1))
		assert.are.equal(3, back(3))
		assert.is_nil(back(4, true))
	end)
end)
