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

--- A call that is coming back: how hard it is now, and where it was
---@class Comeback
---@field difficulty integer
---@field x number
---@field y number

--- Makes the calls that come in, and says how long to wait for each
---@class CallGenerator
---@field _config table The agency's config
---@field _area AreaMap
---@field _random fun(min: integer, max: integer): integer
---@field _chaos fun(): number How much Chaos there is, from 0 to 1
---@field _lastsPercent fun(): integer How long a new call stays open, of the usual
local CallGenerator = class()

local MINUTES_PER_HOUR = 60
--- How finely the weights between calm and chaotic are cut, so that they stay whole numbers
local WEIGHT_STEPS = 100
--- Tries at finding a spot on land before giving up on a call
local MAX_SPOT_TRIES = 200
--- The finest the random numbers are cut when turned into a position
local SPOT_STEPS = 10000

---@param config table `game/config/agency.lua`
---@param area AreaMap
---@param random fun(min: integer, max: integer): integer
---@param chaos fun(): number How much Chaos there is, from 0 to 1
---@param lastsPercent fun(): integer How long a new call stays open, of the usual
---@return CallGenerator
function CallGenerator.new(config, area, random, chaos, lastsPercent)
	local self = setmetatable({
		_config = config,
		_area = area,
		_random = random,
		_chaos = chaos,
		_lastsPercent = lastsPercent,
	}, CallGenerator)
	return self --[[@as CallGenerator]]
end

--- Minutes until the next call, which is sooner the more Chaos there is
---@param self CallGenerator
---@return integer
function CallGenerator:nextInterval()
	local wait = self._random(self._config.callIntervalMin, self._config.callIntervalMax)
	local share = 1 - (1 - self._config.chaoticIntervalShare) * self._chaos()
	return math.floor(wait * share)
end

---@param self CallGenerator
---@return integer difficulty
function CallGenerator:_pickDifficulty()
	local chaos = self._chaos()
	local weights, total = {}, 0
	for difficulty, entry in ipairs(self._config.difficulties) do
		local weight = entry.calm + (entry.chaotic - entry.calm) * chaos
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

	return #self._config.difficulties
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

--- A spot on the land, found by trying points in the box round one of its shapes
---@param self CallGenerator
---@return number? x
---@return number? y
function CallGenerator:_pickSpot()
	local land = self._area.land
	for _ = 1, MAX_SPOT_TRIES do
		local shape = land[self._random(1, #land)]
		local left, top, right, bottom = Polygon.bounds(shape)
		local x = left + (right - left) * self._random(0, SPOT_STEPS) / SPOT_STEPS
		local y = top + (bottom - top) * self._random(0, SPOT_STEPS) / SPOT_STEPS
		if Polygon.contains(shape, x, y) then
			return x, y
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

--- How a call comes back, if it does: one difficulty harder, at the same spot, after a wait
---@param self CallGenerator
---@param call Call
---@return Comeback? comeback
---@return integer? wait Minutes
function CallGenerator:comeback(call)
	if call.returned or self._random(1, 100) > self._config.comebackPercent then
		return nil, nil
	end

	local difficulty = math.min(call.difficulty + 1, #self._config.difficulties)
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
	local lasts = math.floor(usual * self._lastsPercent() / 100)
	return {
		id = 0,
		returned = comeback and true,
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
