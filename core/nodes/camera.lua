local class = require("core.class")
local gamera = require("lib.gamera.gamera")
local Node = require("core.nodes.node")

---@class Camera : Node
---@field _target Node
---@field _gamera table
---@field _scale number
local Camera = class(Node)

---@param worldWidth number
---@param worldHeight number
---@param target Node? Node the camera follows
---@return Camera
function Camera.new(worldWidth, worldHeight, target)
	local self = setmetatable(Node.new(), Camera) --[[@as Camera]]

	self._gamera = gamera.new(-worldWidth / 2, -worldHeight / 2, worldWidth, worldHeight)
	self._target = target or Node.new()
	self._scale = 1.0

	self._gamera:setWindow(0, 0, love.graphics.getDimensions())
	self._gamera:setScale(self._scale)

	return self
end

---@param self Camera
---@param scale number
function Camera:setScale(scale)
	self._scale = scale
	self._gamera:setScale(self._scale)
end

---@param self Camera
---@return number
function Camera:getScale()
	return self._scale
end

---@param self Camera
---@param _dt number
function Camera:update(_dt)
	self._gamera:setPosition(self._target:getPosition():xy())
end

---@param self Camera
---@param fn function
function Camera:draw(fn)
	self._gamera:draw(fn)
end

return Camera
