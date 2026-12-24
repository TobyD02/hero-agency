local class = require("core.class")

--- Whom one unit is after, what its team remembers of them and the way it is taking there
---@class Chase
---@field _sightings Sightings? Its team's. Without any it remembers nothing.
---@field _quarry Unit? The enemy it last went after
---@field _sought Unit? The one it was looking for, out of sight, when it last attacked
---@field _route Vec2[]? The tiles still to step through to where one was last seen
---@field _routeFrom Vec2? Where the unit has to be for the route to hold
---@field _routeTo Vec2?
local Chase = class()

---@return Chase
function Chase.new()
	return setmetatable({}, Chase) --[[@as Chase]]
end

--- Gives it what its team sees
---@param self Chase
---@param sightings Sightings
function Chase:join(sightings)
	self._sightings = sightings
end

--- Whether its team sees an enemy now
---@param self Chase
---@param enemy Unit
---@return boolean
function Chase:sees(enemy)
	return self._sightings ~= nil and self._sightings:sees(enemy)
end

---@param self Chase
---@param enemy Unit
---@return Vec2? tile Where its team last saw them, unless forgotten
function Chase:lastSeen(enemy)
	return self._sightings and self._sightings:lastSeen(enemy)
end

--- Has the whole team forget where an enemy was
---@param self Chase
---@param enemy Unit
function Chase:forget(enemy)
	if self._sightings then
		self._sightings:forget(enemy)
	end
end

--- Takes an enemy as the one it is after
---@param self Chase
---@param enemy Unit
function Chase:after(enemy)
	self._quarry = enemy
end

--- The enemy it is after, until they are down
---@param self Chase
---@return Unit?
function Chase:getQuarry()
	if self._quarry and not self._quarry:isAlive() then
		self._quarry = nil
	end

	return self._quarry
end

--- Stops being after anyone by its own choice
---@param self Chase
function Chase:drop()
	self._quarry, self._sought = nil, nil
end

--- Notes whom it is looking for, if the one it attacks is out of sight
---@param self Chase
---@param enemy Unit?
function Chase:seek(enemy)
	self._sought = enemy
end

---@param self Chase
---@return Unit?
function Chase:getSought()
	return self._sought
end

--- The route kept, if it still leads from there to there
---@param self Chase
---@param from Vec2
---@param to Vec2
---@return Vec2[]?
function Chase:getRoute(from, to)
	if self._routeFrom == from and self._routeTo == to then
		return self._route
	end
end

---@param self Chase
---@param route Vec2[]
---@param from Vec2
---@param to Vec2
function Chase:keepRoute(route, from, to)
	self._route, self._routeFrom, self._routeTo = route, from, to
end

return Chase
