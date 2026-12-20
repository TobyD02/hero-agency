local class = require("core.class")
local Scene = require("core.nodes.scene")
local Constants = require("constants")
local Camera = require("core.nodes.camera")
local EncounterStage = require("game.encounter_stage.encounter_stage")

---@class EncounterStageScene : Scene
---@field _stage EncounterStage
---@field _camera Camera
local EncounterStageScene = class(Scene)

---@return EncounterStageScene
function EncounterStageScene.new()
	local self = setmetatable(Scene.new(), EncounterStageScene)
	return self --[[@as EncounterStageScene]]
end

function EncounterStageScene:onEnter()
	self._stage = EncounterStage.new(40, 80)
	self._camera = Camera.new(200 * Constants.TILE_SIZE, 200 * Constants.TILE_SIZE, self._stage:getPlayer())
end

function EncounterStageScene:draw()
	self._camera:draw(function()
		--- Draw here
		self._stage:draw()
	end)
end

---@param dt number
function EncounterStageScene:update(dt)
	self._stage:update(dt)
	self._camera:update(dt)
end

return EncounterStageScene
