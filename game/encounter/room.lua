local Constants = require("constants")

---@class Room
---@field _layout table<table>
---@field _layoutWidth number
---@field _layoutHeight number
local Room = {}
Room.__index = Room

---@generic TRoom: Room
---@param self TRoom
---@param width number
---@param height number
---@return TRoom
function Room:new(width, height)
	local layout = {}
	for y = 1, height do
		layout[y] = {}
		for x = 1, width do
			layout[y][x] = (y + x) % 2
		end
	end

	local obj = {
		_layout = layout,
		_layoutWidth = width,
		_layoutHeight = height,
	}

	setmetatable(obj, self)
	return obj
end

---@param self Room
function Room:draw()
	for y = 1, self._layoutHeight do
		local row = self._layout[y]
		for x = 1, self._layoutWidth do
			if row[x] == 1 then
				love.graphics.setColor(0.5, 0.7, 0.4)
			else
				love.graphics.setColor(0.1, 0.1, 0.1)
			end

			love.graphics.rectangle(
				"fill",
				Constants.TILE_SIZE * x,
				Constants.TILE_SIZE * y,
				Constants.TILE_SIZE,
				Constants.TILE_SIZE
			)
		end
	end
end

return Room
