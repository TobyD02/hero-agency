local class = require("core.class")
local Polygon = require("core.math.polygon")
local Random = require("core.random")
local definitions = require("game.content.calls")

--- A call that has come in. Plain data, so that it is saved.
---@class Call
---@field id integer
---@field difficulty integer From 1 to 5
---@field kind string Its ID in `game/content/calls.lua`
---@field seed integer What its mission is made from
---@field x number On the area's map
---@field y number
---@field arrivedAt number Minutes
---@field expiresAt number Minutes
---@field returned boolean? Set on a call that has come back, which will not again
---@field beyond boolean? Set on one harder than the agency's size was when it arrived

--- A call that is coming back: how hard it is now, and where it was
---@class Comeback
---@field difficulty integer
---@field x number
---@field y number

--- What the calls depend on of the world, which changes as the campaign goes
---@class CallWorld
---@field chaos fun(): number How much Chaos there is, from 0 to 1
---@field callLastsPercent fun(): integer How long a new call stays open, of the usual
---@field size fun(): integer The agency's size
---@field area fun(): AreaMap The map of what the agency watches

--- Makes the calls that come in, and says how long to wait for each
---@class CallGenerator
---@field _config table The agency's config
---@field _random fun(min: integer, max: integer): integer
---@field _world CallWorld
local CallGenerator = class()

local MINUTES_PER_HOUR = 60
--- How finely the weights between calm and chaotic are cut, so that they stay whole numbers
local WEIGHT_STEPS = 100
--- Tries at finding a spot on land before giving up on a call
local MAX_SPOT_TRIES = 200
--- The finest the random numbers are cut when turned into a position
local SPOT_STEPS = 10000
--- How far in from the map's edges a call is put, so that its dot stays on the map
local EDGE_MARGIN = 20

---@param config table `game/config/agency.lua`
---@param random fun(min: integer, max: integer): integer
---@param world CallWorld
---@return CallGenerator
function CallGenerator.new(config, random, world)
	local self = setmetatable({
		_config = config,
		_random = random,
		_world = world,
	}, CallGenerator)
	return self --[[@as CallGenerator]]
end

--- Minutes until the next call, which goes by the agency's size and is sooner the more Chaos there is
---@param self CallGenerator
---@return integer
function CallGenerator:nextInterval()
	local interval = self._config.callIntervals[self._world.size()]
	local wait = self._random(interval.min, interval.max)
	local share = 1 - (1 - self._config.chaoticIntervalShare) * self._world.chaos()
	return math.floor(wait * share)
end

---@param self CallGenerator
---@return integer difficulty
function CallGenerator:_pickDifficulty()
	local chaos = self._world.chaos()
	local shares = self._config.sizes[self._world.size()]
	local weights, total = {}, 0
	for difficulty, calm in ipairs(shares.calm) do
		local weight = calm + (shares.chaotic[difficulty] - calm) * chaos
		weights[difficulty] = math.floor(weight * WEIGHT_STEPS + 0.5)
		total = total + weights[difficulty]
	end

	local roll = self._random(1, total)
	for difficulty, weight in ipairs(weights) do
		roll = roll - weight
		if roll <= 0 then
			return difficulty
		end
	end

	return #weights
end

--- How many calls come in together
---@param self CallGenerator
---@return integer count
function CallGenerator:callsAtOnce()
	local total = 0
	for _, weight in ipairs(self._config.callsAtOnceWeights) do
		total = total + weight
	end

	local roll = self._random(1, total)
	for count, weight in ipairs(self._config.callsAtOnceWeights) do
		roll = roll - weight
		if roll <= 0 then
			return count
		end
	end

	return #self._config.callsAtOnceWeights
end

--- A spot on the land, found by trying points of the map, so that each part of the land gets its
--- share
---@param self CallGenerator
---@return number? x
---@return number? y
function CallGenerator:_pickSpot()
	local area = self._world.area()
	for _ = 1, MAX_SPOT_TRIES do
		local x = EDGE_MARGIN + (area.width - EDGE_MARGIN * 2) * self._random(0, SPOT_STEPS) / SPOT_STEPS
		local y = EDGE_MARGIN + (area.height - EDGE_MARGIN * 2) * self._random(0, SPOT_STEPS) / SPOT_STEPS
		for _, shape in ipairs(area.land) do
			if Polygon.contains(shape, x, y) then
				return x, y
			end
		end
	end

	return nil, nil
end

--- One of the calls of a difficulty
---@param self CallGenerator
---@param difficulty integer
---@return string id
function CallGenerator:_pickKind(difficulty)
	local ids = {}
	for id, definition in pairs(definitions) do
		if definition.difficulty == difficulty then
			table.insert(ids, id)
		end
	end
	table.sort(ids) -- So that the same seed picks the same one

	return ids[self._random(1, #ids)]
end

--- How a call comes back, if it does: one difficulty harder but no harder than the agency's size, at
--- the same spot, after a wait. One beyond the agency never does.
---@param self CallGenerator
---@param call Call
---@return Comeback? comeback
---@return integer? wait Minutes
function CallGenerator:comeback(call)
	if call.returned or call.beyond or self._random(1, 100) > self._config.comebackPercent then
		return nil, nil
	end

	local difficulty = math.min(call.difficulty + 1, self._world.size())
	local wait = self._random(self._config.comebackDelayMin, self._config.comebackDelayMax)
	return { difficulty = difficulty, x = call.x, y = call.y }, wait
end

--- A call arriving now, without its ID, or nil if no spot on land was found
---@param self CallGenerator
---@param now number Minutes
---@param comeback Comeback? For a call that has come back, rather than a new one
---@return Call?
function CallGenerator:make(now, comeback)
	local x, y, difficulty
	if comeback then
		x, y, difficulty = comeback.x, comeback.y, comeback.difficulty
	else
		x, y = self:_pickSpot()
		if not x or not y then
			return nil
		end
		difficulty = self:_pickDifficulty()
	end

	local usual = self._config.difficulties[difficulty].hours * MINUTES_PER_HOUR
	local lasts = math.floor(usual * self._world.callLastsPercent() / 100)
	return {
		id = 0,
		returned = comeback and true,
		beyond = difficulty > self._world.size() or nil,
		difficulty = difficulty,
		kind = self:_pickKind(difficulty),
		seed = self._random(1, Random.largestSeed),
		x = x,
		y = y,
		arrivedAt = now,
		expiresAt = now + lasts,
	}
end

return CallGenerator
