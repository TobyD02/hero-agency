local characters = require("game.incident.characters")
local class = require("core.class")
local Pathfinding = require("core.math.pathfinding")
local Unit = require("game.incident.unit")
local Vec2 = require("core.math.vec2")

--- The rules of one incident: who is where, orders, fighting and the passing of time. It draws
--- nothing.
---@class Incident
---@field _layout Layout
---@field _heroes Unit[]
---@field _villains Unit[]
---@field _selected Unit
---@field _paused boolean
---@field _slowed boolean
local Incident = class()

local SLOW_TIME_SCALE = 0.25
--- How far a unit looks for an enemy to go after, in tiles of walking
local SIGHT = 7
--- Far enough to hit any of the eight neighbouring tiles
local REACH = 1.5

---@param tiles Vec2[]
---@param character Character
---@return Unit[]
local function unitsAt(tiles, character)
	local units = {}
	for _, tile in ipairs(tiles) do
		table.insert(units, Unit.new(tile, character))
	end
	return units
end

---@param units Unit[]
---@param x number
---@param y number
---@return Unit? unit The living one covering the point
local function unitAt(units, x, y)
	for _, unit in ipairs(units) do
		local unitX, unitY = unit:getPosition():xy()
		if unit:isAlive() and math.abs(x - unitX) <= 0.5 and math.abs(y - unitY) <= 0.5 then
			return unit
		end
	end
end

---@param units Unit[]
---@return boolean
local function anyAlive(units)
	for _, unit in ipairs(units) do
		if unit:isAlive() then
			return true
		end
	end

	return false
end

---@param layout Layout Must have at least one hero starting tile
---@return Incident
function Incident.new(layout)
	local heroes = unitsAt(layout:getStarts(), characters.hero)

	local self = setmetatable({
		_layout = layout,
		_heroes = heroes,
		_villains = unitsAt(layout:getVillainStarts(), characters.villain),
		_selected = heroes[1],
		_paused = false,
		_slowed = false,
	}, Incident)
	return self --[[@as Incident]]
end

---@param self Incident
---@return Layout
function Incident:getLayout()
	return self._layout
end

--- Including those that are down
---@param self Incident
---@return Unit[]
function Incident:getHeroes()
	return self._heroes
end

--- Including those that are down
---@param self Incident
---@return Unit[]
function Incident:getVillains()
	return self._villains
end

---@param self Incident
---@return Unit
function Incident:getSelected()
	return self._selected
end

--- The hero still up covering a point given in tiles
---@param self Incident
---@param x number
---@param y number
---@return Unit?
function Incident:heroAt(x, y)
	return unitAt(self._heroes, x, y)
end

--- The villain still up covering a point given in tiles
---@param self Incident
---@param x number
---@param y number
---@return Unit?
function Incident:villainAt(x, y)
	return unitAt(self._villains, x, y)
end

---@param self Incident
---@param hero Unit
function Incident:select(hero)
	self._selected = hero
end

--- Orders the selected hero to a tile. Refused if it cannot be reached or another unit is bound
--- for it.
---@param self Incident
---@param tile Vec2
---@return boolean ordered
function Incident:orderMove(tile)
	if not self._selected:isAlive() then
		return false
	end

	for _, units in ipairs({ self._heroes, self._villains }) do
		for _, unit in ipairs(units) do
			if unit ~= self._selected and unit:isAlive() and unit:getDestination() == tile then
				return false
			end
		end
	end

	local path = Pathfinding.find(self._selected:getNextTile(), tile, function(x, y)
		return self._layout:isWalkable(x, y)
	end)

	if not path then
		return false
	end

	self._selected:orderMove(path)
	return true
end

--- Orders the selected hero to attack a villain
---@param self Incident
---@param villain Unit
function Incident:orderAttack(villain)
	if self._selected:isAlive() and villain:isAlive() then
		self._selected:orderAttack(villain)
	end
end

--- Whether the two are close enough to hit each other, with no wall corner in the way
---@param self Incident
---@param unit Unit
---@param target Unit
---@return boolean
function Incident:_inReach(unit, target)
	local x, y = unit:getPosition():xy()
	local targetX, targetY = target:getPosition():xy()
	local dx, dy = targetX - x, targetY - y

	return dx * dx + dy * dy <= REACH * REACH
		and self._layout:isWalkable(math.floor(x + 0.5), math.floor(targetY + 0.5))
		and self._layout:isWalkable(math.floor(targetX + 0.5), math.floor(y + 0.5))
end

--- The enemy with the shortest walk to it, if any is within sight
---@param self Incident
---@param unit Unit
---@param enemies Unit[]
---@return Unit?
function Incident:_nearestInSight(unit, enemies)
	local best, bestLength = nil, SIGHT

	for _, enemy in ipairs(enemies) do
		local x, y = unit:getNextTile():xy()
		local enemyX, enemyY = enemy:getNextTile():xy()

		-- The straight line check saves searching for paths that could not be short enough
		if enemy:isAlive() and (enemyX - x) ^ 2 + (enemyY - y) ^ 2 <= SIGHT * SIGHT then
			local path = Pathfinding.find(unit:getNextTile(), enemy:getNextTile(), function(tileX, tileY)
				return self._layout:isWalkable(tileX, tileY)
			end)
			local length = 0

			for _, tile in ipairs(path or {}) do
				local tileX, tileY = tile:xy()
				length = length + math.sqrt((tileX - x) ^ 2 + (tileY - y) ^ 2)
				x, y = tileX, tileY
			end

			if path and length <= bestLength then
				best, bestLength = enemy, length
			end
		end
	end

	return best
end

--- Whether no unit other than these two is on the tile or bound for it
---@param self Incident
---@param tile Vec2
---@param unit Unit
---@param target Unit
---@return boolean
function Incident:_isFree(tile, unit, target)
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

--- Starts one step towards the target, going round other units. The unit waits if it is shut out.
---@param self Incident
---@param unit Unit
---@param target Unit
function Incident:_stepTowards(unit, target)
	local goal = target:getNextTile()

	---@param x number
	---@param y number
	---@return boolean
	local function isOpen(x, y)
		return self._layout:isWalkable(x, y) and self:_isFree(Vec2.new(x, y), unit, target)
	end

	local path = Pathfinding.find(unit:getNextTile(), goal, isOpen)

	if path and path[1] and path[1] ~= goal then
		unit:follow({ path[1] })
	end
end

--- What a unit does by itself or under an attack order. A move order comes before both.
---@param self Incident
---@param unit Unit
---@param enemies Unit[]
function Incident:_act(unit, enemies)
	if not unit:isAlive() or unit:isUnderMoveOrder() then
		return
	end

	local target = unit:getOrderedTarget() or self:_nearestInSight(unit, enemies)

	-- A step under way is finished before anything else
	if not target or unit:getPath()[1] then
		return
	end

	if self:_inReach(unit, target) then
		unit:attack(target)
	else
		self:_stepTowards(unit, target)
	end
end

--- Won once every villain is down, lost once every hero is
---@param self Incident
---@return IncidentOutcome? outcome Nil while both sides are still up
function Incident:getOutcome()
	if not anyAlive(self._heroes) then
		return "lost"
	end

	if not anyAlive(self._villains) then
		return "won"
	end
end

---@param self Incident
function Incident:togglePause()
	self._paused = not self._paused
end

---@param self Incident
function Incident:toggleSlow()
	self._slowed = not self._slowed
end

---@param self Incident
---@return boolean
function Incident:isPaused()
	return self._paused
end

---@param self Incident
---@return boolean
function Incident:isSlowed()
	return self._slowed
end

--- How fast time passes compared with real time. Everything in an incident goes by this.
---@param self Incident
---@return number
function Incident:getTimeScale()
	if self._paused then
		return 0
	end

	return self._slowed and SLOW_TIME_SCALE or 1
end

---@param self Incident
---@param dt number Real seconds
function Incident:update(dt)
	local scaled = dt * self:getTimeScale()
	if scaled == 0 then
		return
	end

	for _, hero in ipairs(self._heroes) do
		self:_act(hero, self._villains)
	end
	for _, villain in ipairs(self._villains) do
		self:_act(villain, self._heroes)
	end

	for _, units in ipairs({ self._heroes, self._villains }) do
		for _, unit in ipairs(units) do
			if unit:isAlive() then
				unit:update(scaled)
			end
		end
	end

	if not self._selected:isAlive() then
		for _, hero in ipairs(self._heroes) do
			if hero:isAlive() then
				self._selected = hero
				break
			end
		end
	end
end

return Incident
