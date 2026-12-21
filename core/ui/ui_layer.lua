local class = require("core.class")

--- What is drawn over the world, placed by the window's edges. It grows with a window bigger than the
--- size it was designed for, but never shrinks, so that text stays readable.
---@class UiLayer
---@field _designWidth number
---@field _designHeight number
---@field _fontSize number
---@field _width number The window's size
---@field _height number
---@field _font love.Font? Made for the scale it is drawn at, when first needed
---@field _fontScale number? The scale `_font` was made for
local UiLayer = class()

---@param designWidth number
---@param designHeight number
---@param fontSize number
---@return UiLayer
function UiLayer.new(designWidth, designHeight, fontSize)
	local self = setmetatable({
		_designWidth = designWidth,
		_designHeight = designHeight,
		_fontSize = fontSize,
		_width = designWidth,
		_height = designHeight,
	}, UiLayer)
	return self --[[@as UiLayer]]
end

---@param self UiLayer
---@param width number
---@param height number
function UiLayer:resize(width, height)
	self._width, self._height = width, height
end

--- Window pixels to a unit of the UI
---@param self UiLayer
---@return number
function UiLayer:getScale()
	return math.max(1, math.min(self._width / self._designWidth, self._height / self._designHeight))
end

--- The window's size in the UI's coordinates
---@param self UiLayer
---@return number width
---@return number height
function UiLayer:getSize()
	local scale = self:getScale()
	return self._width / scale, self._height / scale
end

--- A point in the window as a point of the UI
---@param self UiLayer
---@param x number
---@param y number
---@return number x
---@return number y
function UiLayer:fromScreen(x, y)
	local scale = self:getScale()
	return x / scale, y / scale
end

---@param self UiLayer
---@param drawUi fun() Draws in the UI's coordinates
function UiLayer:draw(drawUi)
	local scale = self:getScale()
	if self._fontScale ~= scale then
		-- Drawn with as many pixels as it will cover, rather than stretched
		self._font = love.graphics.newFont(self._fontSize, "normal", scale)
		self._fontScale = scale
	end

	love.graphics.push("all")
	love.graphics.scale(scale)
	love.graphics.setFont(self._font)
	drawUi()
	love.graphics.pop()
end

return UiLayer
