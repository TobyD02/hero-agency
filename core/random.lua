local bit = require("bit")
local class = require("core.class")

--- A seeded stream of random numbers, the same on every machine (Park and Miller's "minimal
--- standard" generator)
---@class Random
---@field _state integer From 1 to MODULUS - 1
local Random = class()

--- A prime. Every product below it stays exact in a Lua number.
local MODULUS = 2147483647
local MULTIPLIER = 48271
--- Spreads neighbouring IDs apart before they are mixed into a seed
local ID_MULTIPLIER = 69621

---@type integer
Random.largestSeed = MODULUS - 1

---@param state integer
---@return integer
local function advance(state)
	return state * MULTIPLIER % MODULUS
end

--- Any whole number as a state the generator can use, which is never 0
---@param seed integer
---@return integer
local function stateOf(seed)
	local state = seed % MODULUS
	return state == 0 and 1 or state
end

---@param seed integer
---@return Random
function Random.new(seed)
	return setmetatable({ _state = stateOf(seed) }, Random) --[[@as Random]]
end

--- A seed for one thing among many made from the same seed, so that each has its own stream and
--- what it holds doesn't depend on the order they are made in
---@param seed integer
---@param id integer
---@return integer
function Random.derive(seed, id)
	-- The exclusive or keeps the streams of neighbouring IDs from moving in step
	local mixed = bit.bxor(advance(stateOf(seed)), advance(advance(stateOf(id * ID_MULTIPLIER))))
	return advance(stateOf(mixed))
end

--- A whole number from `min` to `max`
---@param self Random
---@param min integer
---@param max integer
---@return integer
function Random:integer(min, max)
	self._state = advance(self._state)
	local fraction = (self._state - 1) / (MODULUS - 1)
	return min + math.floor(fraction * (max - min + 1))
end

--- Where the stream has got to. `Random.new` given it carries on from the same place.
---@param self Random
---@return integer
function Random:getState()
	return self._state
end

--- This stream's `integer` as a plain function, for code that is given one
---@param self Random
---@return fun(min: integer, max: integer): integer
function Random:asFunction()
	return function(min, max)
		return self:integer(min, max)
	end
end

return Random
