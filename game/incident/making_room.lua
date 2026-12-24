local class = require("core.class")
local config = require("game.config.incident")
local Occupancy = require("game.incident.occupancy")
local Vec2 = require("core.math.vec2")

--- Has friends get out of each other's way. One with nothing to do steps aside for one that cannot
--- get by, and one with no place beside its target swaps with a friend there who is not fighting.
--- Only its own side moves anyone.
---@class MakingRoom
---@field _navigator Navigator
---@field _occupancy Occupancy
---@field _threats Threats
---@field _held table<Unit, number> Seconds for which each that has made room is left where it went
local MakingRoom = class()

--- What a unit is doing when it is busy where it stands, or with where it is going
---@type table<ActionId, boolean>
local BUSY = { attack = true, block = true, heal = true, revive = true, treat = true, save = true }

--- What a unit is doing when the one it has chosen is being treated
---@type table<ActionId, boolean>
local TREATING = { heal = true, revive = true, treat = true }

---@param navigator Navigator
---@param occupancy Occupancy
---@param threats Threats
---@return MakingRoom
function MakingRoom.new(navigator, occupancy, threats)
	local self = { _navigator = navigator, _occupancy = occupancy, _threats = threats, _held = {} }
	return setmetatable(self, MakingRoom) --[[@as MakingRoom]]
end

--- Whether a unit has made room, or swapped, too lately to be moved again
---@param self MakingRoom
---@param unit Unit
---@return boolean
function MakingRoom:isHeld(unit)
	return self._held[unit] ~= nil
end

--- Whether a unit is standing with nothing to keep it there, and nothing it has been told
---@param self MakingRoom
---@param unit Unit
---@param friends Unit[]
---@return boolean
function MakingRoom:_isIdle(unit, friends)
	local free = unit:isAlive()
		and unit:isAuto()
		and not unit:getInstructions():getCurrent()
		and not unit:getPath()[1]
		and not BUSY[unit:getDoing()]
		and not self:isHeld(unit)
		and self._threats:getResponse(unit) ~= "flee"
	if not free then
		return false
	end

	for _, friend in ipairs(friends) do
		if friend:getPatient() == unit and TREATING[friend:getDoing()] then
			return false
		end
	end

	return true
end

--- Whether a unit that could not set off has somewhere it needs to be. One with nothing to do moves
--- nobody, or two of them could go on moving each other.
---@param self MakingRoom
---@param unit Unit
---@return boolean
function MakingRoom:_isNeeding(unit)
	return unit:isAlive()
		and not unit:getPath()[1]
		and (
			unit:getDoing() ~= nil
			or unit:getInstructions():getCurrent() ~= nil
			or self._threats:getResponse(unit) == "flee"
		)
end

--- The floor tiles beside one, as near as that to hit from
---@param tile Vec2
---@return { x: number, y: number }[]
local function around(tile)
	local x, y = tile:xy()
	local found = {}
	for dx = -1, 1 do
		for dy = -1, 1 do
			if dx ~= 0 or dy ~= 0 then
				table.insert(found, { x = x + dx, y = y + dy })
			end
		end
	end

	return found
end

--- Whether there is a tile beside whom it is going to that nobody else has
---@param self MakingRoom
---@param unit Unit
---@param target Unit|Civilian
---@return boolean
function MakingRoom:_hasPlaceBeside(unit, target)
	for _, place in ipairs(around(target:getNextTile())) do
		if self._navigator:isPlace(unit, place.x, place.y, target) then
			return true
		end
	end

	return false
end

--- Whether there is no enemy on any tile of a route
---@param self MakingRoom
---@param unit Unit
---@param route Vec2[]
---@return boolean
function MakingRoom:_isClear(unit, route)
	for _, tile in ipairs(route) do
		if self._occupancy:enemyOn(tile, unit) then
			return false
		end
	end

	return true
end

---@param self MakingRoom
---@param unit Unit
function MakingRoom:_hold(unit)
	self._held[unit] = config.giveWayHold
	-- One on patrol does not head back to where it was going
	local patrol = unit:getPatrol()
	if patrol then
		patrol:finish(unit)
	end
end

--- Has a unit with no place beside its target walk to that of the nearest friend there who is not
--- fighting, and the friend to where the unit is
---@param self MakingRoom
---@param unit Unit
---@param target Unit
---@param friends Unit[]
function MakingRoom:_swap(unit, target, friends)
	local best, there, back = nil, nil, nil
	for _, friend in ipairs(friends) do
		if friend ~= unit and self:_isIdle(friend, friends) and self._navigator:inReach(friend, target) then
			local route = self._navigator:routeTo(unit, friend:getNextTile())
			local other = route and self._navigator:routeTo(friend, unit:getNextTile())
			local near = route and other and #route <= config.giveWaySwapSteps and (not there or #route < #there)
			if near and self:_isClear(unit, route --[[@as Vec2[] ]]) and self:_isClear(friend, other --[[@as Vec2[] ]]) then
				best, there, back = friend, route, other
			end
		end
	end

	if best then
		unit:follow(there --[[@as Vec2[] ]])
		best:follow(back --[[@as Vec2[] ]])
		self:_hold(unit)
		self:_hold(best)
	end
end

--- Has an idle unit step to the nearest free tile close by that is not one of those to be kept clear
---@param self MakingRoom
---@param unit Unit
---@param clear table<number, boolean> Occupancy keys
---@return boolean moved
function MakingRoom:_stepAside(unit, clear)
	local startX, startY = unit:getNextTile():xy()
	local radius = config.giveWayRadius

	---@param x number
	---@param y number
	---@return number?
	local function extraFor(x, y)
		local open = not clear[Occupancy.key(x, y)] and self._navigator:isPlace(unit, x, y)
		return open and 0 or nil
	end

	---@param x number
	---@param y number
	---@return boolean
	local function isNear(x, y)
		return math.abs(x - startX) <= radius
			and math.abs(y - startY) <= radius
			and not self._occupancy:enemyOn(Vec2.new(x, y), unit)
	end

	local route = self._navigator:routeToNearest(unit, extraFor, isNear)
	if not route or not route[1] then
		return false
	end

	unit:follow(route)
	self:_hold(unit)
	return true
end

---@class Blocker
---@field unit Unit
---@field index integer How far along the way it is
---@field found integer How many were found before it, which settles ties

---@param a Blocker
---@param b Blocker
---@return boolean
local function isFurtherAlong(a, b)
	if a.index ~= b.index then
		return a.index > b.index
	end
	return a.found < b.found
end

--- Has one idle friend out of the way of a unit that could not set off: of those on its route, or
--- taking the last places beside its goal, the one furthest along that has somewhere to go
---@param self MakingRoom
---@param stuck StuckUnit
---@param friends Unit[]
function MakingRoom:_clearWay(stuck, friends)
	local unit = stuck.unit
	local key = Occupancy.key
	local clear, order = {}, {}
	for index, tile in ipairs(stuck.route) do
		-- Another may have moved out of it already
		if self._occupancy:isFree(tile, unit, stuck.target) then
			return
		end
		local at = key(tile:xy())
		clear[at], order[at] = true, index
	end
	if stuck.target and not self:_hasPlaceBeside(unit, stuck.target) then
		for _, place in ipairs(around(stuck.goal)) do
			local at = key(place.x, place.y)
			clear[at], order[at] = true, order[at] or #stuck.route
		end
	end

	local blocking = {}
	for _, friend in ipairs(friends) do
		local index = order[key(friend:getNextTile():xy())]
		if index and friend ~= unit and friend ~= stuck.target and self:_isIdle(friend, friends) then
			table.insert(blocking, { unit = friend, index = index, found = #blocking })
		end
	end
	table.sort(blocking, isFurtherAlong)

	for _, blocker in ipairs(blocking) do
		if self:_stepAside(blocker.unit, clear) then
			return
		end
	end
end

--- Sees to everyone who could not set off this moment
---@param self MakingRoom
---@param dt number
function MakingRoom:make(dt)
	for unit, left in pairs(self._held) do
		self._held[unit] = left > dt and left - dt or nil
	end

	for _, stuck in ipairs(self._navigator:takeStuck()) do
		local unit, target = stuck.unit, stuck.target
		if self:_isNeeding(unit) then
			local friends = self._occupancy:sideOf(unit)
			if unit:getDoing() == "attack" and target and not self:_hasPlaceBeside(unit, target) then
				self:_swap(unit, target --[[@as Unit]], friends)
			else
				self:_clearWay(stuck, friends)
			end
		end
	end
end

return MakingRoom
