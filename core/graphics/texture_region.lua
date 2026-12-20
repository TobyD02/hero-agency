local class = require("core.class")
---@class TextureRegion
---@field _image love.Image
---@field _quad love.Quad
local TextureRegion = class()

---@param image love.Image
---@param quad love.Quad
---@return TextureRegion
function TextureRegion.new(image, quad)
	local self = setmetatable({ _image = image, _quad = quad }, TextureRegion)
	return self --[[@as TextureRegion]]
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
