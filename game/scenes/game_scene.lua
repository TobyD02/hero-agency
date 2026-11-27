local Scene = require("core.nodes.scene")

local Encounter = require("game.encounter.encounter")
local EncounterRoom = require("game.encounter.encounter_room")
local Camera = require("core.nodes.camera")
local Constants = require("constants")
local Sprite = require("core.nodes.sprite")
local SpriteSheet = require("core.graphics.sprite_sheet")
local Vec2 = require("core.math.vec2")

---@class GameScene : Scene
---@field _target Sprite
---@field _encounter Encounter
---@field _camera Camera
local GameScene = {}
GameScene.__index = GameScene
setmetatable(GameScene, { __index = Scene })

function GameScene:new()
	local obj = Scene.new(self)
	setmetatable(obj, self)

	return obj
end

---@param self GameScene
function GameScene:onEnter()
	local spriteSheet = SpriteSheet:new("Dungeon_Character_2.png", 16, 15, 0, 1)
	self._target = Sprite:new(spriteSheet:getRegion(6))
	self._target:setScale(Vec2.ONE * 2)

	self._encounter = Encounter:new()

	-- Floor 1: 3 rooms
	self._encounter:addEncounterRoom(Vec2:new(-100, 0), EncounterRoom:new(1, "battle", { 4, 5 }))
	self._encounter:addEncounterRoom(Vec2:new(0, 0), EncounterRoom:new(2, "rescue", { 4, 5, 6 }))
	self._encounter:addEncounterRoom(Vec2:new(100, 0), EncounterRoom:new(3, "battle", { 5, 6 }))

	-- Floor 2: 2 rooms
	self._encounter:addEncounterRoom(Vec2:new(-50, -100), EncounterRoom:new(4, "battle", { 7, 8 }))
	self._encounter:addEncounterRoom(Vec2:new(75, -100), EncounterRoom:new(5, "shop", { 8, 9 }))

	-- Floor 3: 4 rooms
	self._encounter:addEncounterRoom(Vec2:new(-150, -200), EncounterRoom:new(6, "battle", { 10 }))
	self._encounter:addEncounterRoom(Vec2:new(-50, -200), EncounterRoom:new(7, "rescue", { 10, 11 }))
	self._encounter:addEncounterRoom(Vec2:new(50, -200), EncounterRoom:new(8, "battle", { 11, 12 }))
	self._encounter:addEncounterRoom(Vec2:new(150, -200), EncounterRoom:new(9, "battle", { 12 }))

	-- Floor 4: 1 room
	self._encounter:addEncounterRoom(Vec2:new(0, -300), EncounterRoom:new(10, "battle", { 13, 14 }))

	-- Floor 5: 3 rooms
	self._encounter:addEncounterRoom(Vec2:new(-100, -400), EncounterRoom:new(11, "battle", { 13 }))
	self._encounter:addEncounterRoom(Vec2:new(0, -400), EncounterRoom:new(12, "shop", { 14 }))

	-- Floor 6: 1 room
	self._encounter:addEncounterRoom(Vec2:new(0, -500), EncounterRoom:new(13, "rescue", { 15 }))
	self._encounter:addEncounterRoom(Vec2:new(50, -500), EncounterRoom:new(14, "rescue", { 15 }))

	-- Floor 7: Boss
	self._encounter:addEncounterRoom(Vec2:new(0, -600), EncounterRoom:new(15, "rescue", {}))

	self._camera = Camera:new(200 * Constants.TILE_SIZE, 200 * Constants.TILE_SIZE, self._target)
end

---@param self GameScene
function GameScene:draw()
	self._camera:draw(function()
		self._encounter:draw()
		self._target:draw()
	end)
end

---@param self GameScene
---@param dt number
function GameScene:update(dt)
	if love.keyboard.isDown("d") then
		self._target:move(5, 0)
	elseif love.keyboard.isDown("a") then
		self._target:move(-5, 0)
	end

	if love.keyboard.isDown("w") then
		self._target:move(0, -5)
	elseif love.keyboard.isDown("s") then
		self._target:move(0, 5)
	end

	print(self._target._position:xy(), self._camera._scale)

	self._camera:update(dt)
end

return GameScene
