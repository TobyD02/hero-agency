local CallGenerator = require("game.agency.call_generator")
local config = require("game.config.agency")
local maps = require("game.content.maps")
local buildings = require("game.content.buildings")
local Polygon = require("core.math.polygon")
local Random = require("core.random")

--- How far apart the spots tried across a map are
local STEP = 4
local CALLS = 500

---@param map AreaMap
---@param x number
---@param y number
---@return boolean
local function onLand(map, x, y)
	for _, shape in ipairs(map.land) do
		if Polygon.contains(shape, x, y) then
			return true
		end
	end
	return false
end

describe("The maps", function()
	it("are one for each size", function()
		assert.are.equal(#buildings, #maps)
	end)

	it("each have somewhere for calls, all of it on land and on the map", function()
		for _, map in ipairs(maps) do
			local generator = CallGenerator.new(config, Random.new(3):asFunction(), {
				area = function()
					return map
				end,
				chaos = function()
					return 0
				end,
				callLastsPercent = function()
					return 100
				end,
				size = function()
					return 1
				end,
			})
			for _ = 1, CALLS do
				local call = assert(generator:make(0), map.name)
				assert(onLand(map, call.x, call.y), map.name)
				assert.is_true(call.x > 0 and call.x < map.width and call.y > 0 and call.y < map.height)
			end
		end
	end)

	it("each have the one before inside them, on their land and of its shape", function()
		assert.is_nil(maps[1].previous)
		for size = 2, #maps do
			local map, before = maps[size], maps[size - 1]
			local within = assert(map.previous, map.name)
			assert.is_near(before.width / before.height, within.width / within.height, 0.001)
			assert.is_true(within.x >= 0 and within.x + within.width <= map.width)
			assert.is_true(within.y >= 0 and within.y + within.height <= map.height)
			for x = within.x, within.x + within.width, STEP do
				for y = within.y, within.y + within.height, STEP do
					assert(onLand(map, x, y), map.name .. " at " .. x .. ", " .. y)
				end
			end
		end
	end)

	it("come out the same every time", function()
		for size, name in pairs({ [1] = "neighbourhood", [3] = "city", [4] = "region" }) do
			package.loaded["game.content.maps." .. name] = nil
			assert.are.same(maps[size], require("game.content.maps." .. name))
		end
	end)
end)
