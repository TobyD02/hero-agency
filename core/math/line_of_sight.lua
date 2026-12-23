--- Whether a straight line between the middles of two tiles of a square grid is clear
local LineOfSight = {}

--- Every tile the line passes through has to be open, ends included, so it is the same both ways. A
--- line through the point where four tiles meet is stopped only if the two it passes between are
--- both closed.
---@param x integer
---@param y integer
---@param otherX integer
---@param otherY integer
---@param isOpen fun(x: integer, y: integer): boolean
---@param passed fun(x: integer, y: integer)? Told of each open tile the line meets, up to where it is stopped
---@return boolean
function LineOfSight.isClear(x, y, otherX, otherY, isOpen, passed)
	local across, down = math.abs(otherX - x), math.abs(otherY - y)
	local stepX = otherX < x and -1 or 1
	local stepY = otherY < y and -1 or 1
	local doneAcross, doneDown = 0, 0

	---@param tileX integer
	---@param tileY integer
	---@return boolean
	local function meets(tileX, tileY)
		local open = isOpen(tileX, tileY)
		if open and passed then
			passed(tileX, tileY)
		end
		return open
	end

	if not meets(x, y) then
		return false
	end

	while doneAcross < across or doneDown < down do
		-- Which of the next column and the next row the line reaches first
		local next = (2 * doneAcross + 1) * down - (2 * doneDown + 1) * across

		if next == 0 then
			local besideX = meets(x + stepX, y)
			local besideY = meets(x, y + stepY)
			if not besideX and not besideY then
				return false
			end
			x, y = x + stepX, y + stepY
			doneAcross, doneDown = doneAcross + 1, doneDown + 1
		elseif next < 0 then
			x, doneAcross = x + stepX, doneAcross + 1
		else
			y, doneDown = y + stepY, doneDown + 1
		end

		if not meets(x, y) then
			return false
		end
	end

	return true
end

return LineOfSight
