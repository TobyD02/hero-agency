local Vec2 = require("core.math.vec2")

--- Moving along a path of tiles
local Walk = {}

--- Goes a distance along the path, taking off the tiles it reaches
---@param position Vec2
---@param path Vec2[] Next one first
---@param distance number In tiles
---@return Vec2 position Where it gets to
function Walk.along(position, path, distance)
	while distance > 0 and path[1] do
		local targetX, targetY = path[1]:xy()
		local x, y = position:xy()
		local dx, dy = targetX - x, targetY - y
		local length = math.sqrt(dx * dx + dy * dy)

		if length <= distance then
			position = Vec2.new(targetX, targetY)
			table.remove(path, 1)
		else
			position = Vec2.new(x + dx / length * distance, y + dy / length * distance)
		end

		distance = distance - length
	end

	return position
end

return Walk
