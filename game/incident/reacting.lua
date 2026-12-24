local class = require("core.class")
local config = require("game.config.incident")
local Vec2 = require("core.math.vec2")

--- What is done about being attacked, as each unit is set to: whether to go for the attacker, or
--- to get away, and where to. Orders and taunts come first.
---@class Reacting
---@field _threats Threats
---@field _navigator Navigator
---@field _occupancy Occupancy
---@field _taunts Taunts
local Reacting = class()

--- What a friend is doing when they are fighting, and so worth running to
---@type table<ActionId, boolean>
local FIGHTING = { attack = true, block = true, support = true }

--- How near, in tiles, an enemy is to a tile that is passing next to them
local BESIDE = 1.5

--- How many tiles further from the enemies a place must be to be worth running to
local GAIN = 1

--- Tiles of walking that being a tile further from the enemies is worth, which puts distance first
local DISTANCE_WORTH = 1000

---@param threats Threats
---@param navigator Navigator
---@param occupancy Occupancy
---@param taunts Taunts
---@return Reacting
function Reacting.new(threats, navigator, occupancy, taunts)
	local self = { _threats = threats, _navigator = navigator, _occupancy = occupancy, _taunts = taunts }
	return setmetatable(self, Reacting) --[[@as Reacting]]
end

--- How a unit under attack is to react, and to whom. Nothing for one that is not, that is not on
--- auto, or that has an order or a taunt to go by.
---@param self Reacting
---@param unit Unit
---@return Reaction? reaction
---@return Unit? attacker
function Reacting:against(unit)
	local attacker = self._threats:getAttacker(unit)
	local told = not unit:isAuto() or unit:getInstructions():getCurrent()
	if not attacker or told or self._taunts:getTaunter(unit) then
		return
	end

	return unit:getTactics():getReaction(), attacker
end

--- Notes what the unit is doing about being attacked
---@param self Reacting
---@param unit Unit
---@param response "flee"|"fight"?
function Reacting:note(unit, response)
	self._threats:respond(unit, response)
end

--- How far a tile is from the nearest enemy, counting no further than anyone sees
---@param x number
---@param y number
---@param enemies Unit[]
---@return number
local function clearance(x, y, enemies)
	local nearest = config.sightRange
	for _, enemy in ipairs(enemies) do
		if enemy:isAlive() then
			local enemyX, enemyY = enemy:getNextTile():xy()
			nearest = math.min(nearest, math.sqrt((enemyX - x) ^ 2 + (enemyY - y) ^ 2))
		end
	end

	return nearest
end

--- Whether one tile is another or any of its eight neighbours
---@param x number
---@param y number
---@param other Vec2
---@return boolean
local function isBeside(x, y, other)
	local otherX, otherY = other:xy()
	return math.abs(otherX - x) <= 1 and math.abs(otherY - y) <= 1
end

--- The friends who are up and fighting
---@param unit Unit
---@param friends Unit[]
---@return Unit[]
local function fighters(unit, friends)
	local found = {}
	for _, friend in ipairs(friends) do
		if friend ~= unit and friend:isAlive() and FIGHTING[friend:getDoing()] then
			table.insert(found, friend)
		end
	end

	return found
end

--- The way to the nearest place that will do, by a way not next to any enemy if there is one
---@param self Reacting
---@param unit Unit
---@param enemies Unit[]
---@param extraFor fun(x: number, y: number): number? As for Navigator:routeToNearest
---@return Vec2[]? route
function Reacting:_wayTo(unit, enemies, extraFor)
	---@param x number
	---@param y number
	---@return boolean
	local function isOpen(x, y)
		return self._occupancy:enemyOn(Vec2.new(x, y), unit) == nil
	end

	local clear = self._navigator:routeToNearest(unit, extraFor, function(x, y)
		return isOpen(x, y) and clearance(x, y, enemies) > BESIDE
	end)

	return clear or self._navigator:routeToNearest(unit, extraFor, isOpen)
end

--- Where to run: beside the nearest friend who is fighting, but not next to an enemy, or with no such
--- place to be got to, to where the enemies seen are furthest off
---@param self Reacting
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@return Vec2[]? route Nil or empty if there is nowhere better than here
function Reacting:_refuge(unit, friends, enemies)
	local found = fighters(unit, friends)
	local startX, startY = unit:getNextTile():xy()
	local here = clearance(startX, startY, enemies)
	for _, friend in ipairs(found) do
		if here > BESIDE and self._navigator:inReach(unit, friend) then
			return
		end
	end

	local route = found[1]
		and self:_wayTo(unit, enemies, function(x, y)
			if clearance(x, y, enemies) <= BESIDE then
				return
			end
			for _, friend in ipairs(found) do
				if isBeside(x, y, friend:getNextTile()) and self._occupancy:isFree(Vec2.new(x, y), unit) then
					return 0
				end
			end
		end)
	if route then
		return route
	end

	return self:_wayTo(unit, enemies, function(x, y)
		local there = clearance(x, y, enemies)
		if there >= here + GAIN and self._occupancy:isFree(Vec2.new(x, y), unit) then
			return (config.sightRange - there) * DISTANCE_WORTH
		end
	end)
end

--- Sets a unit running, a step at a time. With nowhere better to go, the fleeing is over until it
--- is attacked again, which keeps it from turning back and forth.
---@param self Reacting
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[] Those it can see
---@return boolean fleeing
function Reacting:flee(unit, friends, enemies)
	if self._threats:isFleeingOver(unit) then
		return false
	end

	local starting = self._threats:getResponse(unit) ~= "flee"
	if not starting and unit:getPath()[1] then
		return true
	end

	-- Found from the tile being stepped onto, so that one with nowhere to go drops nothing
	local route = self:_refuge(unit, friends, enemies)
	if route and route[1] then
		if starting then
			-- Whatever it was on its way to is left, apart from the step under way
			unit:follow({})
			unit:setRescue(nil)
			unit:setPatient(nil)
		end
		if unit:getPath()[1] or self._navigator:followRoute(unit, route) then
			return true
		end
	end

	self._threats:endFleeing(unit)
	return false
end

return Reacting
