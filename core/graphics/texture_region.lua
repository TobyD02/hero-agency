---@class TextureRegion
---@field _image love.Image
---@field _quad love.Quad
local TextureRegion = {}
TextureRegion.__index = TextureRegion

---@generic TTextureRegion : TextureRegion
---@param self TTextureRegion
---@param image love.Image
---@param quad love.Quad
---@return TTextureRegion
function TextureRegion:new(image, quad)
	local obj = {
		_image = image,
		_quad = quad,
	}

	setmetatable(obj, self)
	return obj
end

---@param self TextureRegion
---@return love.Image
function TextureRegion:getImage()
	return self._image
end

---@param self TextureRegion
---@return love.Quad
function TextureRegion:getQuad()
	return self._quad
end

return TextureRegion
