local class = require("core.class")

--- Who is on which tile, or bound for it. The downed are in nobody's way, or two of them could close
--- off a doorway for good.
---@class Occupancy
---@field _heroes Unit[]
---@field _villains Unit[]
---@field _civilians Civilian[]
local Occupancy = class()

---@param heroes Unit[]
---@param villains Unit[]
---@param civilians Civilian[]
---@return Occupancy
function Occupancy.new(heroes, villains, civilians)
	local self = { _heroes = heroes, _villains = villains, _civilians = civilians }
	return setmetatable(self, Occupancy) --[[@as Occupancy]]
end

--- Whether a civilian still waiting is on the tile
---@param self Occupancy
---@param tile Vec2
---@return boolean
function Occupancy:hasCivilianOn(tile)
	for _, civilian in ipairs(self._civilians) do
		if not civilian:isSaved() and civilian:getPosition() == tile then
			return true
		end
	end

	return false
end

--- Spreads rows far enough apart that no two tiles share a key
local ROW_KEY = 2 ^ 20

--- A number for a tile, for keeping sets of them
---@param x number Whole
---@param y number
---@return number
function Occupancy.key(x, y)
	return y * ROW_KEY + x
end

--- The keys of every tile isFree says no to, gathered at once for a search that asks about many
---@param self Occupancy
---@param unit Unit
---@param target (Unit|Civilian)?
---@return table<number, boolean>
function Occupancy:takenKeys(unit, target)
	local taken = {}
	for _, civilian in ipairs(self._civilians) do
		if not civilian:isSaved() then
			taken[Occupancy.key(civilian:getPosition():xy())] = true
		end
	end
	-- The civilian being saved is the goal, so their tile stays open to the search
	if target then
		taken[Occupancy.key(target:getNextTile():xy())] = nil
	end

	for _, units in ipairs({ self._heroes, self._villains }) do
		for _, other in ipairs(units) do
			if other ~= unit and other ~= target and other:isAlive() then
				taken[Occupancy.key(other:getNextTile():xy())] = true
				taken[Occupancy.key(other:getDestination():xy())] = true
			end
		end
	end

	return taken
end

--- The unit's own side, itself and the downed included
---@param self Occupancy
---@param unit Unit
---@return Unit[]
function Occupancy:sideOf(unit)
	for _, villain in ipairs(self._villains) do
		if villain == unit then
			return self._villains
		end
	end

	return self._heroes
end

--- Whether a unit other than those left out is on its way to the tile or standing on it, or a
--- civilian is waiting there
---@param self Occupancy
---@param tile Vec2
---@param leftOut Unit[]
---@param counts (fun(unit: Unit): boolean)? Units it says no to are left out as well
---@return boolean
function Occupancy:isTaken(tile, leftOut, counts)
	if self:hasCivilianOn(tile) then
		return true
	end

	local ignored = {}
	for _, unit in ipairs(leftOut) do
		ignored[unit] = true
	end

	for _, units in ipairs({ self._heroes, self._villains }) do
		for _, unit in ipairs(units) do
			local counted = not ignored[unit] and unit:isAlive() and (not counts or counts(unit))
			if counted and unit:getDestination() == tile then
				return true
			end
		end
	end

	return false
end

--- The unit of the other side that is on the tile or bound for it, if one is up
---@param self Occupancy
---@param tile Vec2
---@param unit Unit
---@return Unit?
function Occupancy:enemyOn(tile, unit)
	local enemies = self._villains
	for _, villain in ipairs(self._villains) do
		if villain == unit then
			enemies = self._heroes
		end
	end

	for _, enemy in ipairs(enemies) do
		if enemy:isAlive() and (enemy:getNextTile() == tile or enemy:getDestination() == tile) then
			return enemy
		end
	end
end

--- Whether no unit other than these two is on the tile or bound for it
---@param self Occupancy
---@param tile Vec2
---@param unit Unit
---@param target (Unit|Civilian)?
---@return boolean
function Occupancy:isFree(tile, unit, target)
	-- The civilian being saved is the goal, so their tile stays open to the search
	if not (target and tile == target:getNextTile()) and self:hasCivilianOn(tile) then
		return false
	end

	for _, units in ipairs({ self._heroes, self._villains }) do
		for _, other in ipairs(units) do
			if other ~= unit and other ~= target and other:isAlive() then
				if other:getNextTile() == tile or other:getDestination() == tile then
					return false
				end
			end
		end
	end

	return true
end

return Occupancy
