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

	it("gives the basic strike and one other, a punch for the first", function()
		local others = {}
		for seed = 1, 50 do
			local first, second = unpack(generate(seed, 2))
			assert.are.same({ "basic_strike", "punch" }, first.abilities)
			assert.are.equal("basic_strike", second.abilities[1])
			assert.are.equal(2, #second.abilities)
			others[second.abilities[2]] = true
		end
		assert.are.same({ punch = true, guard = true, first_aid = true }, others)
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
