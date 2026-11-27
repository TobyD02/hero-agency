local gamera = require("lib.gamera.gamera")
local Constants = require("constants")
local Node = require("core.nodes.node")

---@class Camera : Node
---@field _target Node
---@field _gamera table
---@field _scale number
local Camera = {}
Camera.__index = Camera

setmetatable(Camera, { { __index = Node } })

---@generic TCamera : Camera
---@param self TCamera
---@param worldWidth number
---@param worldHeight number
---@param target Node|nil
---@return TCamera
function Camera:new(worldWidth, worldHeight, target)
	if target == nil then
		target = Node:new()
	end

	local obj = {
		_gamera = gamera.new(-worldWidth / 2, -worldHeight / 2, worldWidth, worldHeight),
		_target = target,
	}

	obj._scale = 1.0

	obj._gamera:setWindow(0, 0, Constants.WINDOW_WIDTH, Constants.WINDOW_HEIGHT)
	obj._gamera:setScale(obj._scale)

	setmetatable(obj, self)
	return obj
end

---@param self Camera
---@param scale number
function Camera:setScale(scale)
	self._scale = scale
	self._gamera:setScale(self._scale)
end

---@param self Camera
---@param dt number
function Camera:update(dt)
	if self._target == nil then
		return
	end

	self._gamera:setPosition(self._target._position:xy())
end

---@param self Camera
---@param fn function
function Camera:draw(fn)
	self._gamera:draw(fn)
end

return Camera
