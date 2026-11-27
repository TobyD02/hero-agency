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
	self._encounter:generate(20)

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

	if love.keyboard.isDown("z") then
		self._camera:setScale(self._camera._scale + 0.001)
	elseif love.keyboard.isDown("x") then
		self._camera:setScale(self._camera._scale - 0.001)
	end

	print(self._target._position:xy(), self._camera._scale)

	self._camera:update(dt)
end

---@param self GameScene
---@param x number
---@param y number
function GameScene:wheelmoved(x, y)
	if y > 0 then
		self._camera:setScale(self._camera._scale + 0.1)
	elseif y < 0 then
		self._camera:setScale(self._camera._scale - 0.1)
	end
end

return GameScene
