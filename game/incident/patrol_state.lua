local class = require("core.class")

--- What a unit with a home room remembers of its patrol
---@class PatrolState
---@field _home integer The room it patrols
---@field _tile Vec2? Where it is walking to
---@field _rest number Seconds before it sets off again
local PatrolState = class()

---@param room integer
---@param rest number Seconds before it first sets off
---@return PatrolState
function PatrolState.new(room, rest)
	return setmetatable({ _home = room, _rest = rest }, PatrolState) --[[@as PatrolState]]
end

---@param self PatrolState
---@return integer
function PatrolState:getHome()
	return self._home
end

---@param self PatrolState
---@return Vec2?
function PatrolState:getTile()
	return self._tile
end

---@param self PatrolState
---@param tile Vec2
function PatrolState:setTile(tile)
	self._tile = tile
end

--- Gives up on the tile and waits before picking another
---@param self PatrolState
---@param seconds number
function PatrolState:rest(seconds)
	self._tile = nil
	self._rest = seconds
end

--- Lets time pass while resting
---@param self PatrolState
---@param dt number
---@return boolean resting Whether it was still resting
function PatrolState:waitOut(dt)
	if self._rest <= 0 then
		return false
	end

	self._rest = self._rest - dt
	return true
end

return PatrolState
