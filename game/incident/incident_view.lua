local class = require("core.class")
local Constants = require("constants")
local Sprite = require("core.nodes.sprite")
local SpriteSheet = require("core.graphics.sprite_sheet")
local Vec2 = require("core.math.vec2")

--- Draws an incident with its layout centred in the window
---@class IncidentView
---@field _incident Incident
---@field _heroSprite Sprite Shared by all heroes, moved before each draw
---@field _villainSprite Sprite Shared by all villains, moved before each draw
---@field _left number Screen position of the layout's top left corner
---@field _top number
local IncidentView = class()

local TILE = Constants.TILE_SIZE
local HEALTH_BAR_HEIGHT = 4
--- Shown under heroes doing something other than attacking
---@type table<UnitAction, string>
local ACTION_MARKS = { block = "Block", heal = "Heal" }

---@param incident Incident
---@return IncidentView
function IncidentView.new(incident)
	local spriteSheet = SpriteSheet.new(Constants.ASSETS_PATH .. "Dungeon_Character_2.png", 16, 15, 0, 1)
	local heroSprite = Sprite.new(spriteSheet:getRegion(6))
	heroSprite:setScale(Vec2.ONE * 2)
	local villainSprite = Sprite.new(spriteSheet:getRegion(11))
	villainSprite:setScale(Vec2.ONE * 2)

	local width, height = incident:getLayout():getSize()
	local self = setmetatable({
		_incident = incident,
		_heroSprite = heroSprite,
		_villainSprite = villainSprite,
		_left = math.floor((Constants.WINDOW_WIDTH - width * TILE) / 2),
		_top = math.floor((Constants.WINDOW_HEIGHT - height * TILE) / 2),
	}, IncidentView)
	return self --[[@as IncidentView]]
end

--- Converts a screen position to tiles, where whole numbers are tile centres
---@param self IncidentView
---@param x number
---@param y number
---@return number
---@return number
function IncidentView:toTiles(x, y)
	return (x - self._left) / TILE + 0.5, (y - self._top) / TILE + 0.5
end

--- Screen position of the centre of a point given in tiles
---@param self IncidentView
---@param point Vec2
---@return number
---@return number
function IncidentView:toScreen(point)
	local x, y = point:xy()
	return self._left + (x - 0.5) * TILE, self._top + (y - 0.5) * TILE
end

---@param self IncidentView
function IncidentView:_drawLayout()
	local layout = self._incident:getLayout()
	local width, height = layout:getSize()

	for y = 1, height do
		for x = 1, width do
			local left, top = self._left + (x - 1) * TILE, self._top + (y - 1) * TILE

			if layout:isWalkable(x, y) then
				love.graphics.setColor(0.16, 0.16, 0.18)
			else
				love.graphics.setColor(0.45, 0.42, 0.4)
			end
			love.graphics.rectangle("fill", left, top, TILE - 1, TILE - 1)
		end
	end
end

---@param self IncidentView
---@param hero Unit
function IncidentView:_drawPath(hero)
	local points = { self:toScreen(hero:getPosition()) }
	for _, tile in ipairs(hero:getPath()) do
		local x, y = self:toScreen(tile)
		table.insert(points, x)
		table.insert(points, y)
	end

	if #points >= 4 then
		love.graphics.setColor(1, 0.85, 0.3, 0.5)
		love.graphics.line(points)
		love.graphics.circle("fill", points[#points - 1], points[#points], 4)
	end
end

---@param self IncidentView
---@param unit Unit
---@param sprite Sprite
function IncidentView:_drawUnit(unit, sprite)
	local x, y = self:toScreen(unit:getPosition())

	sprite:setPosition(Vec2.new(x, y))
	love.graphics.setColor(1, 1, 1)
	sprite:draw()

	local left, top = x - TILE / 2, y - TILE / 2 - HEALTH_BAR_HEIGHT
	love.graphics.setColor(0.6, 0.15, 0.15)
	love.graphics.rectangle("fill", left, top, TILE, HEALTH_BAR_HEIGHT)
	love.graphics.setColor(0.3, 0.75, 0.3)
	love.graphics.rectangle("fill", left, top, TILE * unit:getHealth() / unit:getMaxHealth(), HEALTH_BAR_HEIGHT)
end

---@param self IncidentView
---@param hero Unit
function IncidentView:_drawAction(hero)
	local mark = ACTION_MARKS[hero:getAction()]
	if mark then
		local x, y = self:toScreen(hero:getPosition())
		love.graphics.setColor(1, 0.85, 0.3)
		love.graphics.printf(mark, x - TILE, y + TILE / 2 - 2, TILE * 2, "center")
	end
end

--- Units that are down are not drawn
---@param self IncidentView
function IncidentView:draw()
	self:_drawLayout()

	for _, hero in ipairs(self._incident:getHeroes()) do
		if hero:isAlive() then
			self:_drawPath(hero)
		end
	end

	for _, hero in ipairs(self._incident:getSelected()) do
		if hero:isAlive() then
			love.graphics.setColor(1, 0.85, 0.3)
			local x, y = self:toScreen(hero:getPosition())
			love.graphics.circle("line", x, y, TILE / 2)

			local target = hero:getOrderedTarget()
			if target then
				love.graphics.setColor(0.9, 0.25, 0.2)
				x, y = self:toScreen(target:getPosition())
				love.graphics.circle("line", x, y, TILE / 2)
			end
		end
	end

	for _, villain in ipairs(self._incident:getVillains()) do
		if villain:isAlive() then
			self:_drawUnit(villain, self._villainSprite)
		end
	end

	for _, hero in ipairs(self._incident:getHeroes()) do
		if hero:isAlive() then
			self:_drawUnit(hero, self._heroSprite)
		end
	end

	-- Over every unit, so a neighbour does not hide them
	for _, hero in ipairs(self._incident:getHeroes()) do
		if hero:isAlive() then
			self:_drawAction(hero)
		end
	end
end

return IncidentView
