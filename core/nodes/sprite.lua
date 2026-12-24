local class = require("core.class")
local Vec2 = require("core.math.vec2")
local Node = require("core.nodes.node")

---@class Sprite : Node
---@field _scale Vec2
---@field _originOffset Vec2
---@field _rotation number
---@field _region TextureRegion
---@field _outline Outline?
local Sprite = class(Node)

local WHITE = { 1, 1, 1 }

---@param region TextureRegion
---@param position Vec2?
---@return Sprite
function Sprite.new(region, position)
	local self = setmetatable(Node.new(position), Sprite) --[[@as Sprite]]

	self._region = region
	self._scale = Vec2.ONE
	self._rotation = 0

	local _, _, width, height = region:getQuad():getViewport()
	-- A whole pixel of the image, so that one of an odd size is not drawn between two on screen
	self._originOffset = Vec2.new(math.floor(width / 2), math.floor(height / 2))

	return self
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
---@param outline Outline? Drawn round the image from now on, one of the same region
function Sprite:setOutline(outline)
	self._outline = outline
end

--- The outline keeps its own colour under a tint, and only fades with it
---@param self Sprite
---@param tint Colour? Multiplies the image's colours. Drawn as it is if left out.
---@param outlineShade number? Multiplies the outline's colour
function Sprite:draw(tint, outlineShade)
	local x, y = self._position:xy()
	local sx, sy = self._scale:xy()
	local ox, oy = self._originOffset:xy()

	local image = self._region:getImage()
	local quad = self._region:getQuad()

	if self._outline then
		local alpha = tint and tint[4] or 1
		self._outline:draw(x, y, self._rotation, sx, sy, ox, oy, outlineShade or 1, alpha)
	end

	love.graphics.setColor(tint or WHITE)
	love.graphics.draw(image, quad, x, y, self._rotation, sx, sy, ox, oy)
end

return Sprite
