local class = require("core.class")
local Scene = require("core.nodes.scene")
local Constants = require("constants")
local Camera = require("core.nodes.camera")
local Incident = require("game.incident.incident")

---@class IncidentScene : Scene
---@field _incident Incident
---@field _camera Camera
local IncidentScene = class(Scene)

---@return IncidentScene
function IncidentScene.new()
	local self = setmetatable(Scene.new(), IncidentScene)
	return self --[[@as IncidentScene]]
end

function IncidentScene:onEnter()
	self._incident = Incident.new(40, 80)
	self._camera = Camera.new(200 * Constants.TILE_SIZE, 200 * Constants.TILE_SIZE, self._incident:getPlayer())
end

function IncidentScene:draw()
	self._camera:draw(function()
		--- Draw here
		self._incident:draw()
	end)
end

---@param dt number
function IncidentScene:update(dt)
	self._incident:update(dt)
	self._camera:update(dt)
end

return IncidentScene
