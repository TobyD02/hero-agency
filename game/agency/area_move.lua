--- Where a spot on one size's map is on a bigger one's, going by where each map says the one before
--- it lies
---@class AreaMove
local AreaMove = {}

--- The only map there was before there was one for each size, which calls in older saves are on
local OLD_WIDTH, OLD_HEIGHT = 800, 600

---@param areas AreaMap[] By size
---@param x number
---@param y number
---@param from integer? The size whose map the spot is on, or nil for the old map
---@param to integer No smaller than `from`
---@return number x
---@return number y
function AreaMove.move(areas, x, y, from, to)
	if not from then
		-- The old map was the neighbourhood, and was all of another shape
		x, y = x * areas[1].width / OLD_WIDTH, y * areas[1].height / OLD_HEIGHT
		from = 1
	end
	for size = from + 1, to do
		local within = assert(areas[size].previous, "the map doesn't say where the one before lies")
		x = within.x + x * within.width / areas[size - 1].width
		y = within.y + y * within.height / areas[size - 1].height
	end

	return x, y
end

return AreaMove
