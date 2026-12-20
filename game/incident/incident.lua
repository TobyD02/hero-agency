local class = require("core.class")
local Node = require("core.nodes.node")
local Constants = require("constants")
local Sprite = require("core.nodes.sprite")
local SpriteSheet = require("core.graphics.sprite_sheet")
local Vec2 = require("core.math.vec2")

---@class Incident : Node
---@field _width number
---@field _height number
---@field _player Sprite
local Incident = class(Node)

---@param width number
---@param height number
---@return Incident
function Incident.new(width, height)
	local self = setmetatable(Node.new(), Incident) --[[@as Incident]]

	local spriteSheet = SpriteSheet.new(Constants.ASSETS_PATH .. "Dungeon_Character_2.png", 16, 15, 0, 1)
	self._player = Sprite.new(spriteSheet:getRegion(6))
	self._player:setScale(Vec2.ONE * 3)

	self._width = width
	self._height = height

	return self
end

---@return Sprite
function Incident:getPlayer()
	return self._player
end

---@param self Incident
function Incident:draw()
	-- Placeholder floor until incidents have layouts
	love.graphics.setColor(1, 1, 1)
	love.graphics.rectangle("line", 0, 0, self._width * Constants.TILE_SIZE, self._height * Constants.TILE_SIZE)

	self._player:draw()
end

---@param _dt number
function Incident:update(_dt)
	local speed = 5
	--- Hmmm - track turns and turn order?
	if love.keyboard.isDown("a") then
		self._player:move(-speed, 0)
	elseif love.keyboard.isDown("d") then
		self._player:move(speed, 0)
	end

	if love.keyboard.isDown("w") then
		self._player:move(0, -speed)
	elseif love.keyboard.isDown("s") then
		self._player:move(0, speed)
	end
end

return Incident
