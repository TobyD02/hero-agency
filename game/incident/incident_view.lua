local class = require("core.class")
local Constants = require("constants")
local look = require("game.config.look")
local Sprite = require("core.nodes.sprite")
local SpriteSheet = require("core.graphics.sprite_sheet")
local Vec2 = require("core.math.vec2")
local Rect = require("core.math.rect")

--- Draws an incident in the world, with its layout centred in the camera's starting area
---@class IncidentView
---@field _incident Incident
---@field _heroSprites table<Unit, Sprite> Moved before each draw
---@field _portraits table<Unit, Sprite> Bigger copies for the hero panels
---@field _villainSprites table<Unit, Sprite> Shared by all with the same look, moved before each draw
---@field _civilianSprite Sprite Shared by all civilians, moved before each draw
---@field _left number World position of the layout's top left corner
---@field _top number
---@field _lineScale number How much lines are widened by, set as each draw starts
local IncidentView = class()

local TILE = Constants.TILE_SIZE
local HEALTH_BAR_HEIGHT = 4
local RESOURCE_BAR_HEIGHT = 3
local STAMINA_SPENT_COLOUR = { 0.32, 0.24, 0.08 }
local STAMINA_COLOUR = { 0.92, 0.7, 0.25 }
local FOCUS_SPENT_COLOUR = { 0.12, 0.18, 0.32 }
local FOCUS_COLOUR = { 0.3, 0.6, 0.95 }
local UNIT_SCALE = 2
local PORTRAIT_SCALE = 3
local BOSS_SCALE = 3
local CIVILIAN_SPRITE = 2
local SAVE_RING_RADIUS = TILE * 0.7
local SAVE_RING_WIDTH = 4
--- Where the ring starts filling: the top of the circle
local SAVE_RING_START = -math.pi / 2
local SAVE_COLOUR = { 0.3, 0.9, 0.3 }
local GRID_WIDTH = 1
local GRID_COLOUR = { 0, 0, 0 }
local PATH_END_RADIUS = 4
local VILLAIN_NAME_COLOUR = { 1, 0.55, 0.5 }
--- A line needs two points, each an x and a y
local MIN_LINE_COORDINATES = 4
local PATH_ALPHA = 0.5
--- How far a hero's label reaches up into their tile
local LABEL_RAISE = 2

local FLOOR_COLOUR = { 0.16, 0.16, 0.18 }
local WALL_COLOUR = { 0.45, 0.42, 0.4 }
--- For tiles discovered but out of sight now
local DIM_FLOOR_COLOUR = { 0.09, 0.09, 0.1 }
local DIM_WALL_COLOUR = { 0.22, 0.2, 0.2 }
local TARGET_COLOUR = { 0.9, 0.25, 0.2 }
local HEALTH_LOST_COLOUR = { 0.6, 0.15, 0.15 }
local HEALTH_COLOUR = { 0.3, 0.75, 0.3 }
local DOWNED_TINT = { 0.35, 0.35, 0.35 }
--- A hero nobody has noticed is faded
local HIDDEN_TINT = { 0.6, 0.7, 1, 0.55 }
--- Added to the name of a hero doing something other than attacking. Kept short, as neighbours are
--- only a tile apart.
---@type table<ActionId, string>
local ACTION_MARKS = { revive = "Aid", heal = "Aid", block = "Guard", save = "Save" }

---@param incident Incident
---@param squad Squad The one the incident was made with
---@return IncidentView
function IncidentView.new(incident, squad)
	local sheet = look.characterSheet
	local spriteSheet = SpriteSheet.new(Constants.ASSETS_PATH .. sheet.file, sheet.tileWidth, sheet.tileHeight, sheet.margin, sheet.spacing)
	local heroSprites, portraits = {}, {}
	for index, member in ipairs(squad:getMembers()) do
		local hero = incident:getHeroes()[index]
		heroSprites[hero] = Sprite.new(spriteSheet:getRegion(member.profile.person.look))
		heroSprites[hero]:setScale(Vec2.ONE * UNIT_SCALE)
		portraits[hero] = Sprite.new(spriteSheet:getRegion(member.profile.person.look))
		portraits[hero]:setScale(Vec2.ONE * PORTRAIT_SCALE)
	end
	local villainSprites, byLook = {}, {}
	for _, villain in ipairs(incident:getVillains()) do
		local number = (villain:getAttributes():getCharacter() --[[@as Profile]]).person.look
		if not byLook[number] then
			byLook[number] = Sprite.new(spriteSheet:getRegion(number))
			byLook[number]:setScale(Vec2.ONE * (villain == incident:getBoss() and BOSS_SCALE or UNIT_SCALE))
		end
		villainSprites[villain] = byLook[number]
	end

	local civilianSprite = Sprite.new(spriteSheet:getRegion(CIVILIAN_SPRITE))
	civilianSprite:setScale(Vec2.ONE * UNIT_SCALE)

	local width, height = incident:getLayout():getSize()
	local self = setmetatable({
		_incident = incident,
		_heroSprites = heroSprites,
		_portraits = portraits,
		_villainSprites = villainSprites,
		_civilianSprite = civilianSprite,
		_left = math.floor((Constants.GAME_WIDTH - width * TILE) / 2),
		_top = math.floor((Constants.GAME_HEIGHT - height * TILE) / 2),
		_lineScale = 1,
	}, IncidentView)
	return self --[[@as IncidentView]]
end

--- Each hero's portrait, to be placed by whoever draws it
---@param self IncidentView
---@return table<Unit, Sprite>
function IncidentView:getPortraits()
	return self._portraits
end

--- The part of the world the layout covers
---@param self IncidentView
---@return Rect
function IncidentView:getBounds()
	local width, height = self._incident:getLayout():getSize()
	return Rect.new(self._left, self._top, width * TILE, height * TILE)
end

--- Converts a world position to tiles, where whole numbers are tile centres
---@param self IncidentView
---@param x number
---@param y number
---@return number
---@return number
function IncidentView:toTiles(x, y)
	return (x - self._left) / TILE + 0.5, (y - self._top) / TILE + 0.5
end

--- World position of the centre of a point given in tiles
---@param self IncidentView
---@param point Vec2
---@return number
---@return number
function IncidentView:toWorld(point)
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

			if self._incident:getVisibility():isDiscovered(x, y) then
				local lit = self._incident:getVisibility():isInSight(x, y)
				local floor = lit and FLOOR_COLOUR or DIM_FLOOR_COLOUR
				local wall = lit and WALL_COLOUR or DIM_WALL_COLOUR
				love.graphics.setColor(layout:isWalkable(x, y) and floor or wall)
				love.graphics.rectangle("fill", left, top, TILE, TILE)
			end
		end
	end

	self:_drawGrid(width, height)
end

--- Smoothed lines rather than gaps between the tiles, which a scaled window would draw unevenly
---@param self IncidentView
---@param width integer In tiles, as is height
---@param height integer
function IncidentView:_drawGrid(width, height)
	local right, bottom = self._left + width * TILE, self._top + height * TILE
	local lineWidth = love.graphics.getLineWidth()
	love.graphics.setColor(GRID_COLOUR)
	local thickness = GRID_WIDTH * self._lineScale
	love.graphics.setLineWidth(thickness)

	-- Each line lies just inside the right or bottom edge of its tiles
	for x = 1, width do
		local lineX = self._left + x * TILE - thickness / 2
		love.graphics.line(lineX, self._top, lineX, bottom)
	end
	for y = 1, height do
		local lineY = self._top + y * TILE - thickness / 2
		love.graphics.line(self._left, lineY, right, lineY)
	end

	love.graphics.setLineWidth(lineWidth)
end

---@param self IncidentView
---@param hero Unit
function IncidentView:_drawPath(hero)
	local points = { self:toWorld(hero:getPosition()) }
	for _, tile in ipairs(hero:getPath()) do
		local x, y = self:toWorld(tile)
		table.insert(points, x)
		table.insert(points, y)
	end

	if #points >= MIN_LINE_COORDINATES then
		local red, green, blue = unpack(look.highlightColour)
		love.graphics.setColor(red, green, blue, PATH_ALPHA)
		love.graphics.line(points)
		love.graphics.circle("fill", points[#points - 1], points[#points], PATH_END_RADIUS)
	end
end

---@param self IncidentView
---@param unit Unit
---@param sprite Sprite
---@param tint Colour? Colours the sprite while it flashes
function IncidentView:_drawUnit(unit, sprite, tint)
	local x, y = self:toWorld(unit:getPosition())

	sprite:setPosition(Vec2.new(x, y))
	sprite:draw(tint)

	local left, top = x - TILE / 2, y - TILE / 2 - HEALTH_BAR_HEIGHT
	love.graphics.setColor(HEALTH_LOST_COLOUR)
	love.graphics.rectangle("fill", left, top, TILE, HEALTH_BAR_HEIGHT)
	love.graphics.setColor(HEALTH_COLOUR)
	love.graphics.rectangle("fill", left, top, TILE * unit:getHealth() / unit:getMaxHealth(), HEALTH_BAR_HEIGHT)
end

--- Stamina and then Focus, below the health bar
---@param self IncidentView
---@param hero Unit
function IncidentView:_drawResources(hero)
	local x, y = self:toWorld(hero:getPosition())
	local left, top = x - TILE / 2, y - TILE / 2
	local bars = {
		{ pool = hero:getEnergy():getPool("stamina"), colour = STAMINA_COLOUR, spent = STAMINA_SPENT_COLOUR },
		{ pool = hero:getEnergy():getPool("focus"), colour = FOCUS_COLOUR, spent = FOCUS_SPENT_COLOUR },
	}

	for index, bar in ipairs(bars) do
		local barTop = top + (index - 1) * RESOURCE_BAR_HEIGHT
		love.graphics.setColor(bar.spent)
		love.graphics.rectangle("fill", left, barTop, TILE, RESOURCE_BAR_HEIGHT)
		love.graphics.setColor(bar.colour)
		love.graphics.rectangle("fill", left, barTop, TILE * bar.pool:get() / bar.pool:getMost(), RESOURCE_BAR_HEIGHT)
	end
end

--- A ring that fills round someone being saved or given first aid
---@param x number
---@param y number
---@param progress number From 0 to 1
local function drawProgress(x, y, progress)
	if progress > 0 then
		local lineWidth = love.graphics.getLineWidth()
		love.graphics.setColor(SAVE_COLOUR)
		love.graphics.setLineWidth(SAVE_RING_WIDTH)
		local finish = SAVE_RING_START + progress * math.pi * 2
		love.graphics.arc("line", "open", x, y, SAVE_RING_RADIUS, SAVE_RING_START, finish)
		love.graphics.setLineWidth(lineWidth)
	end
end

---@param self IncidentView
---@param civilian Civilian
function IncidentView:_drawCivilian(civilian)
	local x, y = self:toWorld(civilian:getPosition())

	self._civilianSprite:setPosition(Vec2.new(x, y))
	love.graphics.setColor(look.textColour)
	self._civilianSprite:draw()
	drawProgress(x, y, civilian:getProgress())
end

---@param self IncidentView
---@param hero Unit
function IncidentView:_drawDowned(hero)
	local x, y = self:toWorld(hero:getPosition())
	local sprite = self._heroSprites[hero]

	sprite:setPosition(Vec2.new(x, y))
	sprite:draw(DOWNED_TINT)
	drawProgress(x, y, hero:getReviveProgress())
end

--- Villains who are down or out of sight and civilians who are saved or not yet found are not drawn
---@param self IncidentView
---@param effects HitEffects
---@param scale number Window pixels to a unit of the world
function IncidentView:draw(effects, scale)
	-- Zoomed out, lines are widened so that none is thinner than a pixel
	self._lineScale = math.max(1, 1 / scale)
	love.graphics.setLineWidth(self._lineScale)
	self:_drawLayout()

	for _, civilian in ipairs(self._incident:getCivilians()) do
		if not civilian:isSaved() and self._incident:hasFound(civilian) then
			self:_drawCivilian(civilian)
		end
	end

	for _, hero in ipairs(self._incident:getHeroes()) do
		if hero:isAlive() then
			self:_drawPath(hero)
		end
	end

	for _, hero in ipairs(self._incident:getSelected()) do
		if hero:isAlive() then
			love.graphics.setColor(look.highlightColour)
			local x, y = self:toWorld(hero:getPosition())
			love.graphics.circle("line", x, y, TILE / 2)

			local target = hero:getOrderedTarget()
			if target and self._incident:isShown(target) then
				love.graphics.setColor(TARGET_COLOUR)
				x, y = self:toWorld(target:getPosition())
				love.graphics.circle("line", x, y, TILE / 2)
			end
		end
	end

	for _, hero in ipairs(self._incident:getHeroes()) do
		if not hero:isAlive() then
			self:_drawDowned(hero)
		end
	end

	for _, villain in ipairs(self._incident:getVillains()) do
		if villain:isAlive() and self._incident:isShown(villain) then
			self:_drawUnit(villain, self._villainSprites[villain], effects:getTint(villain))
		end
	end

	for _, hero in ipairs(self._incident:getHeroes()) do
		if hero:isAlive() then
			local faded = hero:getCover():isHidden() and HIDDEN_TINT or nil
			self:_drawUnit(hero, self._heroSprites[hero], effects:getTint(hero) or faded)
			self:_drawResources(hero)
		end
	end
end

--- The word under a unit's name, if any
---@param unit Unit
---@return string?
local function markFor(unit)
	if not unit:isAlive() then
		return "Down"
	end

	return ACTION_MARKS[unit:getDoing()]
end

--- The word under a hero's name: whether they are sneaking comes before what they are doing
---@param hero Unit
---@return string?
local function heroMarkFor(hero)
	if hero:isAlive() and hero:getAttributes():isSneaking() then
		return hero:getCover():isNoticed() and "Noticed" or "Hidden"
	end

	return markFor(hero)
end

--- What to write under each hero and each villain to be seen, centred on the world position
---@param self IncidentView
---@return { text: string, x: number, y: number, colour: Colour }[]
function IncidentView:getLabels()
	local labels = {}

	---@param unit Unit
	---@param colour Colour
	---@param mark string?
	local function add(unit, colour, mark)
		local name = unit:getName()
		local x, y = self:toWorld(unit:getPosition())
		local text = mark and name .. "\n" .. mark or name
		-- A bigger sprite reaches further down
		local reach = unit == self._incident:getBoss() and TILE / 2 * BOSS_SCALE / UNIT_SCALE or TILE / 2
		table.insert(labels, { text = text, x = x, y = y + reach - LABEL_RAISE, colour = colour })
	end

	for _, villain in ipairs(self._incident:getVillains()) do
		if villain:isAlive() and self._incident:isShown(villain) then
			add(villain, VILLAIN_NAME_COLOUR, markFor(villain))
		end
	end
	for _, hero in ipairs(self._incident:getHeroes()) do
		add(hero, look.highlightColour, heroMarkFor(hero))
	end

	return labels
end

return IncidentView
