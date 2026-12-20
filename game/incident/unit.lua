local class = require("core.class")
local Vec2 = require("core.math.vec2")

--- A character in an incident. Positions are in tiles; whole numbers are tile centres.
---@class Unit
---@field _position Vec2
---@field _speed number Tiles per second
---@field _path Vec2[] Tiles still to step through, next one first
local Unit = class()

---@param tile Vec2
---@param speed number
---@return Unit
function Unit.new(tile, speed)
	local x, y = tile:xy()
	local self = setmetatable({ _position = Vec2.new(x, y), _speed = speed, _path = {} }, Unit)
	return self --[[@as Unit]]
end

---@param self Unit
---@return Vec2
function Unit:getPosition()
	return self._position
end

---@param self Unit
---@return Vec2[]
function Unit:getPath()
	return self._path
end

--- The tile a new path has to start from: the one being stepped onto, or else the one stood on
---@param self Unit
---@return Vec2
function Unit:getNextTile()
	return self._path[1] or self._position
end

--- The tile the unit will end up on
---@param self Unit
---@return Vec2
function Unit:getDestination()
	return self._path[#self._path] or self._position
end

--- Replaces the path with one leading on from getNextTile, so a step under way is finished first
---@param self Unit
---@param path Vec2[]
function Unit:follow(path)
	local newPath = { self._path[1] }
	for _, tile in ipairs(path) do
		table.insert(newPath, tile)
	end
	self._path = newPath
end

---@param self Unit
---@param dt number
function Unit:update(dt)
	local remaining = self._speed * dt

	while remaining > 0 and self._path[1] do
		local targetX, targetY = self._path[1]:xy()
		local x, y = self._position:xy()
		local dx, dy = targetX - x, targetY - y
		local length = math.sqrt(dx * dx + dy * dy)

		if length <= remaining then
			self._position = Vec2.new(targetX, targetY)
			table.remove(self._path, 1)
		else
			self._position = Vec2.new(x + dx / length * remaining, y + dy / length * remaining)
		end

		remaining = remaining - length
	end
end

return Unit
