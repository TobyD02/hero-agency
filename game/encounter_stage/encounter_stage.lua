local class = require("core.class")
local Node = require("core.nodes.node")
local Constants = require("constants")
local Sprite = require("core.nodes.sprite")
local SpriteSheet = require("core.graphics.sprite_sheet")
local StageRoom = require("game.encounter_stage.stage_room")
local Vec2 = require("core.math.vec2")

---@class EncounterStage : Node
---@field _width number
---@field _height number
---@field _player Sprite
---@field _rooms StageRoom[]
local EncounterStage = class(Node)

---@param width number
---@param height number
---@return EncounterStage
function EncounterStage.new(width, height)
	local self = setmetatable(Node.new(), EncounterStage) --[[@as EncounterStage]]

	local spriteSheet = SpriteSheet.new(Constants.ASSETS_PATH .. "Dungeon_Character_2.png", 16, 15, 0, 1)
	self._player = Sprite.new(spriteSheet:getRegion(6))
	self._player:setScale(Vec2.ONE * 3)

	self._width = width
	self._height = height

	self:_generateLayout()

	return self
end

---@return Sprite
function EncounterStage:getPlayer()
	return self._player
end

---@private
---@param self EncounterStage
function EncounterStage:_generateLayout()
	--- TODO: Add size param to this - generate layout and connections procedurally
	--- TODO: ALso add create from file so that we can load in a JSON file?
	local roomOne = StageRoom.newCircle(37)
	local roomTwo = StageRoom.newBox(37)
	local roomThree = StageRoom.newCircle(37)
	local roomFour = StageRoom.newCircle(37)
	local roomFive = StageRoom.newCircle(37)

	roomTwo:connect(roomOne)
	roomThree:connect(roomOne)
	roomFour:connect(roomOne)
	roomFive:connect(roomOne)
	self._rooms = { roomOne, roomTwo, roomThree, roomFour, roomFive }
end

---@param self EncounterStage
function EncounterStage:draw()
	for _, room in ipairs(self._rooms) do
		for y, row in ipairs(room:getCells()) do
			for x, cell in ipairs(row) do
				if cell == 0 then
					love.graphics.setColor(0, 0, 0)
				else
					love.graphics.setColor(1, 1, 1)
				end

				local tileOffset = Vec2.new(x * Constants.TILE_SIZE, y * Constants.TILE_SIZE)
				local drawX, drawY = (room:getPosition() + tileOffset):xy()
				love.graphics.rectangle("fill", drawX, drawY, Constants.TILE_SIZE, Constants.TILE_SIZE)
			end
		end
	end

	self._player:draw()
end

---@param _dt number
function EncounterStage:update(_dt)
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

return EncounterStage
