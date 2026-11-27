---TODO: Add sprite regions/rects

local Vec2 = require("core.math.vec2")
local Node = require("core.nodes.node")
local TextureRegion = require("core.graphics.texture_region")
local Constants = require("constants")

---@class Sprite : Node
---@field _scale Vec2
---@field _originOffset Vec2
---@field _rotation number
---@field _region TextureRegion
local Sprite = {}
Sprite.__index = Sprite

setmetatable(Sprite, { __index = Node })

---@generic TSprite : Sprite
---@param self TSprite
---@param region TextureRegion
---@param position Vec2|nil
---@return TSprite
function Sprite:new(region, position)
	-- Call super
	local obj = Node.new(self, position)

	obj._region = region
	obj._scale = Vec2.ONE
	obj._rotation = 0

	local _, _, width, height = region._quad:getViewport()
	obj._originOffset = Vec2:new(width / 2, height / 2)
	setmetatable(obj, self)

	return obj
end

---@param self Sprite
---@param scale Vec2
function Sprite:setScale(scale)
	self._scale = scale
end

---@param self Sprite
---@param originOffset Vec2
function Sprite:setOriginOffset(originOffset)
	self._originOffset = originOffset
end

---@param self Sprite
---@param rotation number
function Sprite:setRotation(rotation)
	self._rotation = rotation
end

---@param self Sprite
function Sprite:draw()
	local x, y = self._position:xy()
	local sx, sy = self._scale:xy()
	local ox, oy = self._originOffset:xy()

	local image = self._region:getImage()
	local quad = self._region:getQuad()

	love.graphics.setColor(1, 1, 1) -- Set to white
	love.graphics.draw(image, quad, x, y, self._rotation, sx, sy, ox, oy)
end

return Sprite
