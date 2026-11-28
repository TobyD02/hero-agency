local Scene = require("core.nodes.scene")
local Constants = require("constants")
local Camera = require("core.nodes.camera")

---@class EncounterRoomScene : Scene
---@field _target Sprite
local EncounterRoomScene = {}
EncounterRoomScene.__index = EncounterRoomScene
setmetatable(EncounterRoomScene, { __index = Scene })

function EncounterRoomScene:new()
	local obj = Scene.new(self)
	setmetatable(obj, self)

	return obj
end

function EncounterRoomScene:onEnter()
	self._camera = Camera:new(200 * Constants.TILE_SIZE, 200 * Constants.TILE_SIZE, self._target)
end

function EncounterRoomScene:draw()
	self._camera:draw(function()
		--- Draw here
	end)
end

function EncounterRoomScene:update(dt)
	self._camera:update(dt)
end

return EncounterRoomScene
