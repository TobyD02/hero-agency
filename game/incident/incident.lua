local class = require("core.class")
local Pathfinding = require("core.math.pathfinding")
local Unit = require("game.incident.unit")

--- The rules of one incident: who is where, orders and the passing of time. It draws nothing.
---@class Incident
---@field _layout Layout
---@field _heroes Unit[]
---@field _selected Unit
---@field _paused boolean
---@field _slowed boolean
local Incident = class()

local HERO_SPEED = 5
local SLOW_TIME_SCALE = 0.25

---@param layout Layout Must have at least one starting tile
---@return Incident
function Incident.new(layout)
	local heroes = {}
	for _, tile in ipairs(layout:getStarts()) do
		table.insert(heroes, Unit.new(tile, HERO_SPEED))
	end

	local self = setmetatable({
		_layout = layout,
		_heroes = heroes,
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

---@param self Incident
---@return Unit[]
function Incident:getHeroes()
	return self._heroes
end

---@param self Incident
---@return Unit
function Incident:getSelected()
	return self._selected
end

--- The hero covering a point given in tiles
---@param self Incident
---@param x number
---@param y number
---@return Unit?
function Incident:heroAt(x, y)
	for _, hero in ipairs(self._heroes) do
		local heroX, heroY = hero:getPosition():xy()
		if math.abs(x - heroX) <= 0.5 and math.abs(y - heroY) <= 0.5 then
			return hero
		end
	end
end

---@param self Incident
---@param hero Unit
function Incident:select(hero)
	self._selected = hero
end

--- Orders the selected hero to a tile. Refused if it cannot be reached or another hero is bound
--- for it.
---@param self Incident
---@param tile Vec2
---@return boolean ordered
function Incident:orderMove(tile)
	for _, hero in ipairs(self._heroes) do
		if hero ~= self._selected and hero:getDestination() == tile then
			return false
		end
	end

	local path = Pathfinding.find(self._selected:getNextTile(), tile, function(x, y)
		return self._layout:isWalkable(x, y)
	end)

	if not path then
		return false
	end

	self._selected:follow(path)
	return true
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

	for _, hero in ipairs(self._heroes) do
		hero:update(scaled)
	end
end

return Incident
