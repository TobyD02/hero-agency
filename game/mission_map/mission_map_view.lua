local class = require("core.class")
local Constants = require("constants")
local Vec2 = require("core.math.vec2")
local Sprite = require("core.nodes.sprite")
local SpriteSheet = require("core.graphics.sprite_sheet")

--- Draws a mission map to fit the window, start at the bottom
---@class MissionMapView
---@field _map MissionMap
---@field _positions table<number, Vec2> Screen position of each stop, by id
---@field _sprites table<MissionStopType, Sprite> The start has none
---@field _hero Sprite
local MissionMapView = class()

local FLOOR_SPACING = 90
local STOP_SPACING = 180
local STOP_RADIUS = 30
local HERO_OFFSET = 40
local LABEL_WIDTH = 80
local LABEL_GAP = 8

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
---@return MissionMapView
function MissionMapView.new(map)
	local self = setmetatable({ _map = map, _positions = {} }, MissionMapView) --[[@as MissionMapView]]

	local spriteSheet = SpriteSheet.new(Constants.ASSETS_PATH .. "Dungeon_Character_2.png", 16, 15, 0, 1)
	self._sprites = {
		combat = newSprite(spriteSheet, 1, 3),
		rescue = newSprite(spriteSheet, 10, 3),
		supply = newSprite(spriteSheet, 8, 3),
		boss = newSprite(spriteSheet, 14, 4),
	}
	self._hero = newSprite(spriteSheet, 6, 2)

	local floors = map:getFloors()
	local bottom = (Constants.WINDOW_HEIGHT + (#floors - 1) * FLOOR_SPACING) / 2

	for floor, stops in ipairs(floors) do
		for index, stop in ipairs(stops) do
			local x = Constants.WINDOW_WIDTH / 2 + (index - (#stops + 1) / 2) * STOP_SPACING
			local y = bottom - (floor - 1) * FLOOR_SPACING

			self._positions[stop.id] = Vec2.new(x, y)
		end
	end

	return self
end

--- The stop under a screen position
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
---@param over boolean Whether the mission is over, so that no stop is shown as open to move to
function MissionMapView:draw(hovered, over)
	local current = self._map:getCurrentStop()

	love.graphics.setLineWidth(2)

	for id, position in pairs(self._positions) do
		for _, connectedId in ipairs(self._map:getStop(id).connections) do
			local stopX, stopY = position:xy()
			local connectedX, connectedY = self._positions[connectedId]:xy()

			if id == current.id and not over then
				love.graphics.setColor(1, 0.85, 0.3)
			else
				love.graphics.setColor(0.35, 0.35, 0.35)
			end

			love.graphics.line(stopX, stopY, connectedX, connectedY)
		end
	end

	for id, position in pairs(self._positions) do
		local stop = self._map:getStop(id)
		local x, y = position:xy()
		local reachable = not over and self._map:isReachable(id)

		-- Cover the line ends so they don't run behind the sprite
		if reachable and hovered == stop then
			love.graphics.setColor(0.45, 0.38, 0.15)
		else
			love.graphics.setColor(0.12, 0.12, 0.12)
		end
		love.graphics.circle("fill", x, y, STOP_RADIUS)

		if reachable then
			love.graphics.setColor(1, 0.85, 0.3)
		elseif stop.outcome == "won" then
			love.graphics.setColor(0.35, 0.8, 0.4)
		elseif stop.outcome == "lost" then
			love.graphics.setColor(0.85, 0.3, 0.3)
		else
			love.graphics.setColor(0.35, 0.35, 0.35)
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

	-- On the left, clear of the hero
	if hovered then
		local x, y = self._positions[hovered.id]:xy()
		local textHeight = love.graphics.getFont():getHeight()
		love.graphics.setColor(1, 1, 1)
		love.graphics.printf(STOP_NAMES[hovered.type], x - STOP_RADIUS - LABEL_GAP - LABEL_WIDTH, y - textHeight / 2, LABEL_WIDTH, "right")
	end
end

return MissionMapView
