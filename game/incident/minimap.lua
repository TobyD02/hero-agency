local class = require("core.class")
local Rect = require("core.math.rect")

--- A run of discovered tiles alike along a row
---@class MinimapRun
---@field x integer The first tile, as is y
---@field y integer
---@field length integer
---@field wall boolean
---@field lit boolean Seen now

---@alias MinimapMarkKind "hero"|"villain"|"civilian"

--- Someone on the minimap, where they are in tiles
---@class MinimapMark
---@field kind MinimapMarkKind
---@field x number
---@field y number
---@field selected boolean
---@field down boolean

--- A small box, in UI coordinates, holding the whole of what has been discovered, scaled to fit and
--- centred. It goes by what has been discovered alone, so that its scale gives nothing away. It
--- works out what is in it and where, and `MinimapView` draws it.
---@class Minimap
---@field _incident Incident
---@field _revision integer? What had been seen when the runs were worked out
---@field _runs MinimapRun[]
---@field _minX number The left edge of what is discovered, in tiles, where whole numbers are centres
---@field _minY number
---@field _originX number Where that edge is in the box
---@field _originY number
---@field _scale number UI units to a tile
local Minimap = class()

local LEFT = 8
local TOP = 8
local WIDTH = 220
local HEIGHT = 160
--- Kept clear inside the box's edges
local PADDING = 4

---@param incident Incident
---@return Minimap
function Minimap.new(incident)
	return setmetatable({ _incident = incident, _runs = {}, _minX = 0, _minY = 0, _originX = 0, _originY = 0, _scale = 1 }, Minimap) --[[@as Minimap]]
end

---@return Rect
function Minimap.getBounds()
	return Rect.new(LEFT, TOP, WIDTH, HEIGHT)
end

---@param x number
---@param y number
---@return boolean
function Minimap:covers(x, y)
	return Minimap.getBounds():contains(x, y)
end

--- Fits what has been discovered in the box
---@param self Minimap
---@param minX integer The first and last discovered tiles each way
---@param minY integer
---@param maxX integer
---@param maxY integer
function Minimap:_fit(minX, minY, maxX, maxY)
	local across, down = maxX - minX + 1, maxY - minY + 1
	self._scale = math.min((WIDTH - PADDING * 2) / across, (HEIGHT - PADDING * 2) / down)
	self._minX, self._minY = minX - 0.5, minY - 0.5
	self._originX = LEFT + (WIDTH - across * self._scale) / 2
	self._originY = TOP + (HEIGHT - down * self._scale) / 2
end

--- Works the tiles out again, if what is seen may have changed since they last were
---@param self Minimap
function Minimap:_refresh()
	local revision = self._incident:getVisibility():getRevision()
	if revision == self._revision then
		return
	end
	self._revision = revision

	local layout = self._incident:getLayout()
	local width, height = layout:getSize()
	local runs = {}
	local minX, minY, maxX, maxY = width, height, 1, 1

	for y = 1, height do
		local run
		for x = 1, width do
			if self._incident:getVisibility():isDiscovered(x, y) then
				minX, minY, maxX, maxY = math.min(minX, x), math.min(minY, y), math.max(maxX, x), math.max(maxY, y)
				local wall, lit = not layout:isWalkable(x, y), self._incident:getVisibility():isInSight(x, y)
				if run and run.x + run.length == x and run.wall == wall and run.lit == lit then
					run.length = run.length + 1
				else
					run = { x = x, y = y, length = 1, wall = wall, lit = lit }
					table.insert(runs, run)
				end
			end
		end
	end

	self._runs = runs
	self:_fit(minX, minY, math.max(minX, maxX), math.max(minY, maxY))
end

--- The discovered tiles
---@param self Minimap
---@return MinimapRun[]
function Minimap:getRuns()
	self:_refresh()
	return self._runs
end

--- UI units to a tile
---@param self Minimap
---@return number
function Minimap:getScale()
	self:_refresh()
	return self._scale
end

--- Where a point given in tiles is in the box
---@param self Minimap
---@param x number
---@param y number
---@return number x
---@return number y
function Minimap:toBox(x, y)
	self:_refresh()
	return self._originX + (x - self._minX) * self._scale, self._originY + (y - self._minY) * self._scale
end

--- The point in tiles that a point of the UI stands for. One outside the box counts as on its edge,
--- so that a drag may run off it.
---@param self Minimap
---@param x number
---@param y number
---@return number x
---@return number y
function Minimap:toTiles(x, y)
	self:_refresh()
	x = math.max(LEFT, math.min(x, LEFT + WIDTH))
	y = math.max(TOP, math.min(y, TOP + HEIGHT))
	return self._minX + (x - self._originX) / self._scale, self._minY + (y - self._originY) / self._scale
end

--- A part of the world given in tiles, as the part of the box it covers, cut off at the box's edges
---@param self Minimap
---@param left number
---@param top number
---@param right number
---@param bottom number
---@return Rect
function Minimap:getOutline(left, top, right, bottom)
	local fromX, fromY = self:toBox(left, top)
	local toX, toY = self:toBox(right, bottom)
	fromX, toX = math.max(LEFT, math.min(fromX, LEFT + WIDTH)), math.max(LEFT, math.min(toX, LEFT + WIDTH))
	fromY, toY = math.max(TOP, math.min(fromY, TOP + HEIGHT)), math.max(TOP, math.min(toY, TOP + HEIGHT))
	return Rect.new(fromX, fromY, toX - fromX, toY - fromY)
end

--- Those the map itself would show: every hero, the villains up and in sight, and the civilians
--- found and not yet saved. Heroes come last, so that they are drawn on top.
---@param self Minimap
---@return MinimapMark[]
function Minimap:getMarks()
	local marks = {}

	---@param kind MinimapMarkKind
	---@param who Unit|Civilian
	---@param selected boolean?
	---@param down boolean?
	local function add(kind, who, selected, down)
		local x, y = who:getPosition():xy()
		table.insert(marks, { kind = kind, x = x, y = y, selected = selected == true, down = down == true })
	end

	for _, civilian in ipairs(self._incident:getCivilians()) do
		if not civilian:isSaved() and self._incident:hasFound(civilian) then
			add("civilian", civilian)
		end
	end
	for _, villain in ipairs(self._incident:getVillains()) do
		if villain:isAlive() and self._incident:isShown(villain) then
			add("villain", villain)
		end
	end
	for _, hero in ipairs(self._incident:getHeroes()) do
		add("hero", hero, hero:isAlive() and self._incident:isSelected(hero), not hero:isAlive())
	end

	return marks
end

return Minimap
