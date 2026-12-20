local class = require("core.class")
local TextureRegion = require("core.graphics.texture_region")

---@class SpriteSheet
---@field _image love.Image
---@field _regions table<integer, TextureRegion>
local SpriteSheet = class()

---@param imagePath string Path relative to the project root
---@param quadWidth number
---@param quadHeight number
---@param quadSeparationX number?
---@param quadSeparationY number?
---@param quadOffsetX number?
---@param quadOffsetY number?
---@return SpriteSheet
function SpriteSheet.new(imagePath, quadWidth, quadHeight, quadSeparationX, quadSeparationY, quadOffsetX, quadOffsetY)
	local obj = {
		_image = love.graphics.newImage(imagePath),
		_regions = {},
	}

	if quadSeparationX == nil then
		quadSeparationX = 0
	end

	if quadSeparationY == nil then
		quadSeparationY = 0
	end

	if quadOffsetX == nil then
		quadOffsetX = 0
	end

	if quadOffsetY == nil then
		quadOffsetY = 0
	end

	local imageWidth, imageHeight = obj._image:getDimensions()
	local columns = math.floor((imageWidth - quadOffsetX + quadSeparationX) / (quadWidth + quadSeparationX))
	local rows = math.floor((imageHeight - quadOffsetY + quadSeparationY) / (quadHeight + quadSeparationY))

	for row = 0, rows - 1 do
		for column = 0, columns - 1 do
			local x = quadOffsetX + column * (quadWidth + quadSeparationX)
			local y = quadOffsetY + row * (quadHeight + quadSeparationY)

			local quad = love.graphics.newQuad(x, y, quadWidth, quadHeight, imageWidth, imageHeight)
			local region = TextureRegion.new(obj._image, quad)

			table.insert(obj._regions, region)
		end
	end

	return setmetatable(obj, SpriteSheet) --[[@as SpriteSheet]]
end

---@param self SpriteSheet
---@param index integer
---@return TextureRegion
function SpriteSheet:getRegion(index)
	return self._regions[index]
end

return SpriteSheet
