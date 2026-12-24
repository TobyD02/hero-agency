local config = require("game.config.mission")
local calls = require("game.content.calls")
local MissionPlan = require("game.mission_map.mission_plan")
local Random = require("core.random")

---@param kind string
---@param seed integer
---@param agencySize integer?
---@return MissionPlan
local function planFor(kind, seed, agencySize)
	local call = { id = 1, kind = kind, difficulty = calls[kind].difficulty, seed = seed }
	return MissionPlan.new(call --[[@as Call]], Random.new(seed):asFunction(), agencySize or #config.difficulties)
end

describe("MissionPlan", function()
	it("has a call of every difficulty", function()
		local found = {}
		for _, definition in pairs(calls) do
			found[definition.difficulty] = true
		end

		for difficulty = 1, #config.difficulties do
			assert.is_true(found[difficulty])
		end
	end)

	it("sizes a mission by the agency's size as well as the difficulty", function()
		for agencySize = 1, #config.difficulties do
			for kind, definition in pairs(calls) do
				local own = config.smallAgencies[agencySize]
				local expected = own and own[definition.difficulty] or config.difficulties[definition.difficulty]

				assert.are.equal(expected, planFor(kind, 1, agencySize).size)
			end
		end
		assert.are.equal(2, planFor("mugging", 1, 1).size.maxVillains)
		assert.are.equal(config.difficulties[1], planFor("mugging", 1, 2).size)
	end)

	it("makes a route as long as the difficulty allows, ending as it should", function()
		for kind, definition in pairs(calls) do
			local size = config.difficulties[definition.difficulty]

			for seed = 1, 50 do
				local plan = planFor(kind, seed)
				local floors = plan.map:getFloors()
				local last = floors[#floors][1]

				assert.is_true(#floors - 1 >= size.minStops and #floors - 1 <= size.maxStops)
				assert.are.equal(size, plan.size)
				assert.are.equal(size.boss, last.type == "boss")
				if definition.stopType then
					assert.are.equal(definition.stopType, last.type)
				end

				for _, floor in ipairs(floors) do
					for _, stop in ipairs(floor) do
						assert.is_true(stop.type ~= "supply" or #floors - 1 >= config.minStopsForSupply)
					end
				end
			end
		end
	end)
end)
