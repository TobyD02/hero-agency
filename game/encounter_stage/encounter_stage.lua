local Node = require("core.nodes.node")
local Constants = require("constants")
local Sprite = require("core.nodes.sprite")
local SpriteSheet = require("core.graphics.sprite_sheet")
local StageRoom = require("game.encounter_stage.stage_room")
local StageRoomConnection = require("game.encounter_stage.stage_room_connection")
local Vec2 = require("core.math.vec2")

---@class EncounterStage : Node
---@field _width number
---@field _height number
---@field _player Sprite
---@field _rooms StageRoom[]
local EncounterStage = {}
EncounterStage.__index = EncounterStage

setmetatable(EncounterStage, { __index = Node })

---@generic TEncounterStage : EncounterStage
---@param self TEncounterStage
---@param width number
---@param height number
---@return TEncounterStage
function EncounterStage:new(width, height)
	local obj = Node.new(self)
	setmetatable(obj, self)

	local spriteSheet = SpriteSheet:new("Dungeon_Character_2.png", 16, 15, 0, 1)
	self._player = Sprite:new(spriteSheet:getRegion(6))
	self._player:setScale(Vec2.ONE * 3)

	obj._width = width
	obj._height = height

	obj:_generateLayout()

	return obj
end

---@private
---@param self EncounterStage
function EncounterStage:_generateLayout()
	--- TODO: Add size param to this - generate layout and connections procedurally
	--- TODO: ALso add create from file so that we can load in a JSON file?
	local roomOne = StageRoom:newCircle(37)
	local roomTwo = StageRoom:newBox(37)
	local roomThree = StageRoom:newCircle(37)
	local roomFour = StageRoom:newCircle(37)
	local roomFive = StageRoom:newCircle(37)

	roomTwo:connect(roomOne)
	roomThree:connect(roomOne)
	roomFour:connect(roomOne)
	roomFive:connect(roomOne)
	self._rooms = { roomOne, roomTwo, roomThree, roomFour, roomFive }
end

---@param self EncounterStage
function EncounterStage:draw()
	for _, room in ipairs(self._rooms) do
		for y, row in ipairs(room._cells) do
			for x, cell in ipairs(row) do
				if cell == 0 then
					love.graphics.setColor(0, 0, 0)
				else
					love.graphics.setColor(1, 1, 1)
				end

				local x, y = (room._position + Vec2:new(x * Constants.TILE_SIZE, y * Constants.TILE_SIZE)):xy()
				love.graphics.rectangle("fill", x, y, Constants.TILE_SIZE, Constants.TILE_SIZE)
			end
		end
	end

	self._player:draw()
end

function EncounterStage:update(dt)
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
