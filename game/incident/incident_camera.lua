local class = require("core.class")
local Minimap = require("game.incident.minimap")
local MinimapView = require("game.incident.minimap_view")
local Vec2 = require("core.math.vec2")

--- What moves an incident's camera: keys, drags, the selection and the minimap
---@class IncidentCamera
---@field _camera Camera
---@field _view IncidentView
---@field _incident Incident
---@field _minimap Minimap
local IncidentCamera = class()

--- How far the arrow keys pan each second, in the world
local PAN_SPEED = 600

---@param camera Camera Already sized to the window
---@param incident Incident
---@param view IncidentView
---@param windowWidth number The size the camera shows unzoomed
---@param windowHeight number
---@return IncidentCamera
function IncidentCamera.new(camera, incident, view, windowWidth, windowHeight)
	local self = setmetatable({ _camera = camera, _view = view, _incident = incident, _minimap = Minimap.new(incident) }, IncidentCamera) --[[@as IncidentCamera]]

	local bounds = view:getBounds()
	camera:setLimits(bounds)
	local _, _, width, height = bounds:getValues()
	if width > windowWidth or height > windowHeight then
		self:centreOnSelected()
	end

	return self
end

---@param self IncidentCamera
function IncidentCamera:centreOnSelected()
	local centre = self._incident:getSelectedCentre()
	if centre then
		self._camera:centreOn(self._view:toWorld(centre))
	end
end

--- Pans while the keys for it are held, paused or not
---@param self IncidentCamera
---@param input Input
---@param dt number
function IncidentCamera:panByKeys(input, dt)
	local x = (input:isHeld("pan_right") and 1 or 0) - (input:isHeld("pan_left") and 1 or 0)
	local y = (input:isHeld("pan_down") and 1 or 0) - (input:isHeld("pan_up") and 1 or 0)
	self._camera:pan(x * PAN_SPEED * dt, y * PAN_SPEED * dt)
end

--- The world follows the pointer while it is dragged to pan
---@param self IncidentCamera
---@param input Input
function IncidentCamera:panByDrag(input)
	local dragX, dragY = input:takeDrag("pan")
	if dragX and dragY then
		local scale = self._camera:getScale()
		self._camera:pan(-dragX / scale, -dragY / scale)
	end
end

--- A window position in tiles
---@param self IncidentCamera
---@param x number
---@param y number
---@return number
---@return number
function IncidentCamera:toTiles(x, y)
	return self._view:toTiles(self._camera:toWorld(x, y))
end

--- Whether a point in UI coordinates is on the minimap
---@param self IncidentCamera
---@param uiX number
---@param uiY number
---@return boolean
function IncidentCamera:onMinimap(uiX, uiY)
	return self._minimap:covers(uiX, uiY)
end

--- Moves to the point the minimap has at a point in UI coordinates
---@param self IncidentCamera
---@param uiX number
---@param uiY number
function IncidentCamera:lookAt(uiX, uiY)
	local tileX, tileY = self._minimap:toTiles(uiX, uiY)
	self._camera:centreOn(self._view:toWorld(Vec2.new(tileX, tileY)))
end

---@param self IncidentCamera
function IncidentCamera:drawMinimap()
	local left, top, width, height = self._camera:getView():getValues()
	local fromX, fromY = self._view:toTiles(left, top)
	local toX, toY = self._view:toTiles(left + width, top + height)
	MinimapView.draw(self._minimap, fromX, fromY, toX, toY)
end

return IncidentCamera
