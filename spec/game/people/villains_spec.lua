local config = require("game.config.villains")
local growth = require("game.config.growth")
local Growth = require("game.people.growth")
local Random = require("core.random")
local Villains = require("game.people.villains")

--- Enough seeds to meet every level either side of the squad's
local SEEDS = 50

local ROLES = { "dps", "tank", "healer" }

---@param level integer
---@param seed integer
---@return Person[]
local function generate(level, seed)
	return Villains.generate(ROLES, level, Random.new(seed):asFunction(), {})
end

describe("Villains", function()
	it("are within a level of the squad, and within the levels there are", function()
		for seed = 1, SEEDS do
			for _, level in ipairs({ 1, 8, growth.mostLevel }) do
				for _, person in ipairs(generate(level, seed)) do
					assert.is_true(math.abs(person.level - level) <= config.levelSpread)
					assert.is_true(person.level >= 1 and person.level <= growth.mostLevel)
				end
			end
		end
	end)

	it("have spent their points and answered their offers", function()
		for _, person in ipairs(generate(growth.mostLevel, 1)) do
			assert.are.equal(0, person.unspentPoints)
			assert.are.same({}, person.offers)
		end
	end)

	it("gain abilities as they go up, without passing the most they can hold", function()
		local gained = 0
		for seed = 1, SEEDS do
			local dps = generate(growth.mostLevel, seed)[1]
			gained = gained + #Growth.extraAbilities(dps)
			assert.is_false(#Growth.extraAbilities(dps) > 3)
		end

		assert.is_true(gained > 0)
	end)

	it("are the same from the same seed and squad level", function()
		assert.are.same(generate(12, 7), generate(12, 7))
	end)

	it("avoid the first names taken", function()
		local taken = {}
		for _, person in ipairs(generate(1, 3)) do
			taken[person.firstName] = true
		end

		for _, person in ipairs(Villains.generate(ROLES, 1, Random.new(3):asFunction(), taken)) do
			assert.is_nil(taken[person.firstName])
		end
	end)
end)
