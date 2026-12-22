local config = require("game.config.mission")
local MissionMap = require("game.mission_map.mission_map")
local Random = require("core.random")

local FLOOR_COUNT = 8

--- Calls `check` with many different generated maps
---@param check fun(map: MissionMap)
---@param floorCount integer?
local function forManyMaps(check, floorCount)
	for seed = 1, 200 do
		math.randomseed(seed)
		check(MissionMap.new(floorCount or FLOOR_COUNT, math.random, "boss"))
	end
end

--- The most supply stops any route through the map passes, checking none has two in a row
---@param map MissionMap
---@return integer
local function mostSupplies(map)
	---@param stop MissionStop
	---@return integer
	local function from(stop)
		local most = 0
		for _, id in ipairs(stop.connections) do
			local after = map:getStop(id)
			assert.is_false(stop.type == "supply" and after.type == "supply")
			most = math.max(most, from(after))
		end

		return most + (stop.type == "supply" and 1 or 0)
	end

	return from(map:getFloors()[1][1])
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

	it("ends in an ordinary incident unless told what the last stop is", function()
		for seed = 1, 50 do
			math.randomseed(seed)
			local last = MissionMap.new(FLOOR_COUNT, math.random):getFloors()[FLOOR_COUNT][1]

			assert.is_true(last.type == "combat" or last.type == "rescue")
		end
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

	it("lets a route pass no more supply stops than its size allows, never two in a row", function()
		for _, floorCount in ipairs({ 5, FLOOR_COUNT, 12 }) do
			local allowed = math.floor(floorCount / config.floorsPerSupply)
			local highest = 0

			forManyMaps(function(map)
				local most = mostSupplies(map)
				assert.is_true(most <= allowed)
				highest = math.max(highest, most)
			end, floorCount)

			assert.are.equal(allowed, highest)
		end
	end)

	it("has more combat than rescues, and more rescues than supply stops", function()
		local counts = { combat = 0, rescue = 0, supply = 0 }

		forManyMaps(function(map)
			for _, floor in ipairs(map:getFloors()) do
				for _, stop in ipairs(floor) do
					counts[stop.type] = (counts[stop.type] or 0) + 1
				end
			end
		end)

		assert.is_true(counts.combat > counts.rescue)
		assert.is_true(counts.rescue > counts.supply)
	end)

	it("makes the same map from the same seed", function()
		local first = MissionMap.new(FLOOR_COUNT, Random.new(5):asFunction())
		local again = MissionMap.new(FLOOR_COUNT, Random.new(5):asFunction())
		local other = MissionMap.new(FLOOR_COUNT, Random.new(6):asFunction())

		assert.are.same(first:getFloors(), again:getFloors())
		assert.are_not.same(first:getFloors(), other:getFloors())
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

	it("tells the route taken from what is next, ahead and gone", function()
		math.randomseed(3)
		local map = MissionMap.new(FLOOR_COUNT, math.random, "boss")
		local start = map:getCurrentStop()
		local first = start.connections[1]
		local boss = map:getFloors()[FLOOR_COUNT][1].id

		assert.are.equal("taken", map:getStopState(start.id))
		assert.are.equal("next", map:getStopState(first))
		assert.are.equal("next", map:getLinkState(start.id, first))
		assert.are.equal("ahead", map:getStopState(boss))

		assert.is_true(map:moveTo(first))

		assert.are.equal("taken", map:getStopState(first))
		assert.are.equal("taken", map:getLinkState(start.id, first))
		for _, stop in ipairs(map:getFloors()[2]) do
			if stop.id ~= first then
				assert.are.equal("gone", map:getStopState(stop.id))
				assert.are.equal("gone", map:getLinkState(stop.id, stop.connections[1]))
				assert.are.equal("gone", map:getLinkState(start.id, stop.id))
			end
		end
		assert.are.equal("ahead", map:getStopState(boss))
	end)
end)

