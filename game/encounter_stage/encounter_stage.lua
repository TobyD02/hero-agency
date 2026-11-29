local Node = require("core.nodes.node")
local Constants = require("constants")
local Sprite = require("core.nodes.sprite")
local SpriteSheet = require("core.graphics.sprite_sheet")
local StageRoom = require("game.encounter_stage.stage_room")
local StageRoomConnection = require("game.encounter_stage.stage_room_connection").StageRoomConnection
local ConnectionDirection = require("game.encounter_stage.stage_room_connection").ConnectionDirection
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

	obj._width = width
	obj._height = height

	obj:_generateLayout()

	return obj
end

---@private
---@param self EncounterStage
function EncounterStage:_generateLayout()
	local roomOne = StageRoom:new({
		{ 1, 1, 1, 1, 1, 1 },
		{ 1, 0, 0, 0, 0, 1 },
		{ 1, 0, 0, 0, 0, 1 },
		{ 1, 0, 0, 0, 0, 0 },
		{ 1, 0, 0, 0, 0, 1 },
		{ 1, 0, 0, 0, 0, 1 },
		{ 1, 1, 1, 1, 1, 1 },
	}, {
		StageRoomConnection:new(ConnectionDirection.right, Vec2:new(5, 3)),
	})

	local roomTwo = StageRoom:new({
		{ 1, 1, 1, 1, 1, 1 },
		{ 0, 0, 0, 0, 0, 1 },
		{ 1, 1, 1, 0, 0, 1 },
		{ 1, 1, 1, 0, 0, 1 },
		{ 1, 0, 0, 0, 0, 1 },
		{ 1, 0, 0, 0, 0, 0 },
		{ 1, 1, 1, 1, 1, 1 },
	}, {
		StageRoomConnection:new(ConnectionDirection.left, Vec2:new(0, 1)),
		StageRoomConnection:new(ConnectionDirection.right, Vec2:new(5, 5)),
	})

	local roomThree = StageRoom:new({
		{ 1, 1, 1, 1, 1, 1 },
		{ 0, 0, 0, 0, 0, 0 },
		{ 1, 1, 1, 1, 1, 1 },
	}, {
		StageRoomConnection:new(ConnectionDirection.left, Vec2:new(0, 1)),
		StageRoomConnection:new(ConnectionDirection.right, Vec2:new(5, 1)),
	})

	roomTwo:connect(roomOne, ConnectionDirection.left)
	roomThree:connect(roomTwo, ConnectionDirection.left)
	self._rooms = { roomOne, roomTwo, roomThree }
	print(roomOne._position:xy())
	print(roomTwo._position:xy())
	print(roomThree._position:xy())

	--- So at this point i will have rooms prefabbed (explicit above in this instance)
	--- each StageRoom will have a position - which i can then add connection position to to find global coord for connection
	--- I will that need to stich connection points.
	--- i.e.:
	---		- Room 1 has connection point (4, 5) and position (24, 24)
	---		- Room 2 has connection point (1, 2)
	---		- Room 2 needs to be positioned so that its local (1, 2) is in the same global position as Room 1 (4, 5)
	---		- This would be (24 + 4, 24 + 5) = (28, 29)
	---		- So room 2 position would be (28 - 1, 29 - 2) = (27, 27) - right????
	---		- This assumes that rooms are drawn/positioned from top left
	---	As a rule:
	---		- I think rooms should only allow connections points along their "square" edges.
	---		- So a none square room would need to construct a path towards an edge point
end

---@param self EncounterStage
function EncounterStage:draw()
	--- Stage should be a grid
	--- Within that grid, should create small stages
	--- Each stage should be given atleast 1 door
	-- for x = 1, self._width do
	-- 	for y = 1, self._height do
	-- 		local xPos = (x - self._width / 2) * Constants.TILE_SIZE
	-- 		local yPos = (y - self._height / 2) * Constants.TILE_SIZE
	--
	-- 		love.graphics.setColor({ 0.3, 0.3, 0.3 })
	-- 		love.graphics.rectangle(
	-- 			"fill",
	-- 			(xPos - (Constants.TILE_SIZE / 2) + 2),
	-- 			(yPos - (Constants.TILE_SIZE / 2) + 2),
	-- 			(Constants.TILE_SIZE - 4),
	-- 			(Constants.TILE_SIZE - 4)
	-- 		)
	-- 	end
	-- end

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
