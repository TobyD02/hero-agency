local class = require("core.class")
local Log = require("core.log")

--- A line one texel wide round the shape of an image region, drawn just outside its opaque texels.
--- It is drawn by itself, under or over the region, so that a tint on one leaves the other as it was.
---@class Outline
---@field _shader love.Shader
---@field _image love.Image
---@field _quad love.Quad The region grown by a texel all round, to have room for the line
---@field _bounds number[] The region in texture coordinates, outside which nothing is the shape
---@field _texelSize number[]
---@field _colour Colour
local Outline = class()

--- A texel is part of the shape if it is in the region and more opaque than not. Neighbouring
--- regions of the same image are left out of it.
local SHADER = [[
extern vec4 regionBounds;
extern vec2 texelSize;

float solid(Image image, vec2 at) {
	if (at.x < regionBounds.x || at.y < regionBounds.y || at.x >= regionBounds.z || at.y >= regionBounds.w) {
		return 0.0;
	}
	return step(0.5, Texel(image, at).a);
}

vec4 effect(vec4 colour, Image image, vec2 at, vec2 screen) {
	vec2 across = vec2(texelSize.x, 0.0);
	vec2 down = vec2(0.0, texelSize.y);
	float beside = max(
		max(solid(image, at - across), solid(image, at + across)),
		max(solid(image, at - down), solid(image, at + down))
	);
	return vec4(colour.rgb, colour.a * beside * (1.0 - solid(image, at)));
}
]]

--- The shader all outlines are drawn with, or nil, with a warning, if it does not compile
---@param newShader fun(code: string): love.Shader
---@return love.Shader?
function Outline.compile(newShader)
	local compiled, result = pcall(newShader, SHADER)
	if not compiled then
		Log.warning("No outlines, as their shader failed to compile", { error = result })
		return nil
	end

	return result
end

---@param shader love.Shader From `compile`
---@param region TextureRegion
---@param colour Colour
---@return Outline
function Outline.new(shader, region, colour)
	local image = region:getImage()
	local imageWidth, imageHeight = image:getDimensions()
	local x, y, width, height = region:getQuad():getViewport()

	return setmetatable({
		_shader = shader,
		_image = image,
		_quad = love.graphics.newQuad(x - 1, y - 1, width + 2, height + 2, imageWidth, imageHeight),
		_bounds = { x / imageWidth, y / imageHeight, (x + width) / imageWidth, (y + height) / imageHeight },
		_texelSize = { 1 / imageWidth, 1 / imageHeight },
		_colour = colour,
	}, Outline) --[[@as Outline]]
end

--- The arguments from x to oy are those the region itself is drawn with
---@param self Outline
---@param x number
---@param y number
---@param rotation number
---@param sx number
---@param sy number
---@param ox number
---@param oy number
---@param shade number Multiplies the colour: 1 leaves it as it is
---@param alpha number
function Outline:draw(x, y, rotation, sx, sy, ox, oy, shade, alpha)
	local previous = love.graphics.getShader()
	local red, green, blue = unpack(self._colour)

	self._shader:send("regionBounds", self._bounds)
	self._shader:send("texelSize", self._texelSize)
	love.graphics.setShader(self._shader)
	love.graphics.setColor(red * shade, green * shade, blue * shade, alpha)
	-- The grown quad starts a texel earlier, so its origin is a texel further in
	love.graphics.draw(self._image, self._quad, x, y, rotation, sx, sy, ox + 1, oy + 1)
	love.graphics.setShader(previous)
end

return Outline
