local Constants = require("constants")
local TextureRegion = require("core.graphics.texture_region")

---@class SpriteSheet
---@field _image love.Image
---@field _regions table<integer, TextureRegion>
local SpriteSheet = {}
SpriteSheet.__index = SpriteSheet

---@generic TSpriteSheet : SpriteSheet
---@param self TSpriteSheet
---@param imagePath string
---@param quadWidth number
---@param quadHeight number
---@param quadSeparationX number|nil
---@param quadSeparationY number|nil
---@param quadOffsetX number|nil
---@param quadOffsetY number|nil
---@return TSpriteSheet
function SpriteSheet:new(imagePath, quadWidth, quadHeight, quadSeparationX, quadSeparationY, quadOffsetX, quadOffsetY)
	local obj = {
		_image = love.graphics.newImage(Constants.ASSETS_PATH .. imagePath),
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
			local region = TextureRegion:new(obj._image, quad)

			table.insert(obj._regions, region)
		end
	end

	setmetatable(obj, self)
	return obj
end

---@param self SpriteSheet
---@param index integer
---@return TextureRegion
function SpriteSheet:getRegion(index)
	return self._regions[index]
end

return SpriteSheet
