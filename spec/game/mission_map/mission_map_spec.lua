local MissionMap = require("game.mission_map.mission_map")

local FLOOR_COUNT = 8

--- Calls `check` with many different generated maps
---@param check fun(map: MissionMap)
local function forManyMaps(check)
	for seed = 1, 200 do
		math.randomseed(seed)
		check(MissionMap.new(FLOOR_COUNT, math.random))
	end
end

describe("MissionMap", function()
	it("runs from a single start to a single boss", function()
		forManyMaps(function(map)
			local floors = map:getFloors()

			assert.are.equal(FLOOR_COUNT, #floors)
			assert.are.equal(1, #floors[1])
			assert.are.equal("start", floors[1][1].type)
			assert.are.equal(1, #floors[FLOOR_COUNT])
			assert.are.equal("boss", floors[FLOOR_COUNT][1].type)
			assert.are.equal(floors[1][1], map:getCurrentStop())
		end)
	end)

	it("connects every stop upwards and from below, without repeats or crossings", function()
		forManyMaps(function(map)
			local floors = map:getFloors()

			for floor = 1, FLOOR_COUNT - 1 do
				local indexOf = {}
				for index, stop in ipairs(floors[floor + 1]) do
					indexOf[stop.id] = index
				end

				local reached = {}
				local furthest = 1

				for _, stop in ipairs(floors[floor]) do
					assert.is_true(#stop.connections > 0)

					local seen = {}
					for _, id in ipairs(stop.connections) do
						local index = indexOf[id]
						assert.is_not_nil(index)
						assert.is_nil(seen[id])
						-- A connection left of one from an earlier stop would cross it
						assert.is_true(index >= furthest)

						seen[id] = true
						reached[id] = true
						furthest = index
					end
				end

				for _, stop in ipairs(floors[floor + 1]) do
					assert.is_true(reached[stop.id])
				end
			end
		end)
	end)

	it("has a floor of rescues, so that every route has one", function()
		forManyMaps(function(map)
			local found = false

			for _, floor in ipairs(map:getFloors()) do
				local rescues = 0
				for _, stop in ipairs(floor) do
					rescues = rescues + (stop.type == "rescue" and 1 or 0)
				end
				found = found or rescues == #floor
			end

			assert.is_true(found)
		end)
	end)

	it("moves only to stops connected to the current one", function()
		math.randomseed(1)
		local map = MissionMap.new(FLOOR_COUNT, math.random)
		local start = map:getCurrentStop()
		local boss = map:getFloors()[FLOOR_COUNT][1]
		local nextId = start.connections[1]

		assert.is_false(map:moveTo(boss.id))
		assert.is_false(map:moveTo(start.id))
		assert.are.equal(start, map:getCurrentStop())

		assert.is_true(map:moveTo(nextId))
		assert.are.equal(nextId, map:getCurrentStop().id)
		assert.is_false(map:isReachable(start.id))
	end)
end)
