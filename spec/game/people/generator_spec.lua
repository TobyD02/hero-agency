local Generator = require("game.people.generator")
local Random = require("core.random")
local statList = require("game.people.stats")

---@param seed integer
---@param count integer
---@return Person[]
local function generate(seed, count)
	return Generator.generate(count, Random.new(seed):asFunction())
end

describe("people Generator", function()
	it("gives the same people for the same seed", function()
		assert.are.same(generate(5, 2), generate(5, 2))
		assert.are_not.same(generate(5, 2), generate(6, 2))
	end)

	it("spreads 12 points over six stats that start at 8", function()
		for seed = 1, 50 do
			local total = 0
			for _, stat in ipairs(statList) do
				local value = generate(seed, 1)[1].stats[stat.name]
				assert.is_true(value >= 8)
				total = total + value
			end
			assert.are.equal(60, total)
		end
	end)

	it("gives the basic abilities and one to three others, none twice", function()
		local counts, others = {}, {}
		for seed = 1, 200 do
			local abilities = generate(seed, 1)[1].abilities
			assert.are.same({ "basic_strike", "guard", "first_aid", "taunt", "basic_sneak" }, { unpack(abilities, 1, 5) })
			counts[#abilities - 5] = true

			local seen = {}
			for _, id in ipairs(abilities) do
				assert.is_nil(seen[id])
				seen[id] = true
			end
			for index = 6, #abilities do
				others[abilities[index]] = true
			end
		end

		assert.are.same({ true, true, true }, counts)
		for _, id in ipairs(require("game.config.people").abilityChoices) do
			assert.is_true(others[id])
		end
	end)

	it("shares no name or look within a squad", function()
		for seed = 1, 50 do
			local first, second = unpack(generate(seed, 2))
			assert.are_not.equal(first.firstName, second.firstName)
			assert.are_not.equal(first.lastName, second.lastName)
			assert.are_not.equal(first.look, second.look)
		end
	end)

	it("can make more people than there are looks", function()
		assert.are.equal(8, #generate(1, 8))
	end)
end)
