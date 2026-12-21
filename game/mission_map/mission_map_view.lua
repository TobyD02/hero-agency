local class = require("core.class")
local Constants = require("constants")
local look = require("game.config.look")
local Vec2 = require("core.math.vec2")
local Sprite = require("core.nodes.sprite")
local SpriteSheet = require("core.graphics.sprite_sheet")

--- Draws a mission map in the world, centred in the camera's starting area with the start at the bottom
---@class MissionMapView
---@field _map MissionMap
---@field _positions table<number, Vec2> World position of each stop, by id
---@field _sprites table<MissionStopType, Sprite> The start has none
---@field _hero Sprite
local MissionMapView = class()

local FLOOR_SPACING = 90
--- The most of the starting height that the floors spread over, so a long map still fits
local MAP_HEIGHT = 630
local STOP_SPACING = 180
local STOP_RADIUS = 30
local HERO_OFFSET = 40
local LINE_WIDTH = 2
local STOP_SCALE = 3
local BOSS_SCALE = 4
local HERO_SCALE = 2

local COMBAT_SPRITE = 1
local RESCUE_SPRITE = 10
local SUPPLY_SPRITE = 8
local BOSS_SPRITE = 14

local STOP_COLOUR = { 0.12, 0.12, 0.12 }
local STOP_HOVER_COLOUR = { 0.45, 0.38, 0.15 }
--- Outlines and connections that lead nowhere the player can go now
local IDLE_COLOUR = { 0.35, 0.35, 0.35 }
local WON_COLOUR = { 0.35, 0.8, 0.4 }

---@type table<MissionStopType, string>
local STOP_NAMES = { start = "Start", combat = "Combat", rescue = "Rescue", supply = "Supply", boss = "Boss" }

---@param spriteSheet SpriteSheet
---@param index integer
---@param scale number
---@return Sprite
local function newSprite(spriteSheet, index, scale)
	local sprite = Sprite.new(spriteSheet:getRegion(index))
	sprite:setScale(Vec2.ONE * scale)

	return sprite
end

---@param map MissionMap
---@param heroLook integer Sprite number of the hero shown on the map
---@return MissionMapView
function MissionMapView.new(map, heroLook)
	local self = setmetatable({ _map = map, _positions = {} }, MissionMapView) --[[@as MissionMapView]]

	local sheet = look.characterSheet
	local spriteSheet = SpriteSheet.new(Constants.ASSETS_PATH .. sheet.file, sheet.tileWidth, sheet.tileHeight, sheet.margin, sheet.spacing)
	self._sprites = {
		combat = newSprite(spriteSheet, COMBAT_SPRITE, STOP_SCALE),
		rescue = newSprite(spriteSheet, RESCUE_SPRITE, STOP_SCALE),
		supply = newSprite(spriteSheet, SUPPLY_SPRITE, STOP_SCALE),
		boss = newSprite(spriteSheet, BOSS_SPRITE, BOSS_SCALE),
	}
	self._hero = newSprite(spriteSheet, heroLook, HERO_SCALE)

	local floors = map:getFloors()
	local spacing = math.min(FLOOR_SPACING, MAP_HEIGHT / (#floors - 1))
	local bottom = (Constants.GAME_HEIGHT + (#floors - 1) * spacing) / 2

	for floor, stops in ipairs(floors) do
		for index, stop in ipairs(stops) do
			local x = Constants.GAME_WIDTH / 2 + (index - (#stops + 1) / 2) * STOP_SPACING
			local y = bottom - (floor - 1) * spacing

			self._positions[stop.id] = Vec2.new(x, y)
		end
	end

	return self
end

--- The stop under a world position
---@param self MissionMapView
---@param x number
---@param y number
---@return MissionStop?
function MissionMapView:stopAt(x, y)
	for id, position in pairs(self._positions) do
		local stopX, stopY = position:xy()

		if (x - stopX) ^ 2 + (y - stopY) ^ 2 <= STOP_RADIUS ^ 2 then
			return self._map:getStop(id)
		end
	end

	return nil
end

---@param self MissionMapView
---@param hovered MissionStop?
function MissionMapView:draw(hovered)
	local current = self._map:getCurrentStop()

	love.graphics.setLineWidth(LINE_WIDTH)

	for id, position in pairs(self._positions) do
		for _, connectedId in ipairs(self._map:getStop(id).connections) do
			local stopX, stopY = position:xy()
			local connectedX, connectedY = self._positions[connectedId]:xy()

			if id == current.id then
				love.graphics.setColor(look.highlightColour)
			else
				love.graphics.setColor(IDLE_COLOUR)
			end

			love.graphics.line(stopX, stopY, connectedX, connectedY)
		end
	end

	for id, position in pairs(self._positions) do
		local stop = self._map:getStop(id)
		local x, y = position:xy()
		local reachable = self._map:isReachable(id)

		-- Cover the line ends so they don't run behind the sprite
		if reachable and hovered == stop then
			love.graphics.setColor(STOP_HOVER_COLOUR)
		else
			love.graphics.setColor(STOP_COLOUR)
		end
		love.graphics.circle("fill", x, y, STOP_RADIUS)

		if reachable then
			love.graphics.setColor(look.highlightColour)
		elseif stop.outcome == "won" then
			love.graphics.setColor(WON_COLOUR)
		elseif stop.outcome == "lost" then
			love.graphics.setColor(look.dangerColour)
		else
			love.graphics.setColor(IDLE_COLOUR)
		end
		love.graphics.circle("line", x, y, STOP_RADIUS)

		local sprite = self._sprites[stop.type]
		if sprite then
			sprite:setPosition(position)
			sprite:draw()
		end
	end

	local currentX, currentY = self._positions[current.id]:xy()
	self._hero:setPosition(Vec2.new(currentX + HERO_OFFSET, currentY))
	self._hero:draw()
end

--- A stop's name, and the world position to write it to the left of, clear of the hero
---@param self MissionMapView
---@param stop MissionStop
---@return string name
---@return number x
---@return number y
function MissionMapView:getLabel(stop)
	local x, y = self._positions[stop.id]:xy()
	return STOP_NAMES[stop.type], x - STOP_RADIUS, y
end

return MissionMapView
