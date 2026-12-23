--- The shade over the icon of an ability that is cooling down, which uncovers it clockwise from the
--- top
local CooldownSweep = {}

--- Where the icon is uncovered from: straight up
local TOP = -math.pi / 2
local SHADE_COLOUR = { 0, 0, 0, 0.65 }

--- The angles of the part still covered
---@param share number How much of the cooldown is still to run, from 1 down to 0
---@return number from
---@return number to
function CooldownSweep.angles(share)
	local finish = TOP + math.pi * 2
	return finish - share * math.pi * 2, finish
end

--- Shades what is still covered of an icon
---@param bounds Rect
---@param share number Above 0
function CooldownSweep.draw(bounds, share)
	local x, y, width, height = bounds:getValues()
	local from, to = CooldownSweep.angles(share)

	-- The scissor is in window pixels, whatever the UI is scaled by
	local left, top = love.graphics.transformPoint(x, y)
	local right, bottom = love.graphics.transformPoint(x + width, y + height)
	love.graphics.setScissor(left, top, right - left, bottom - top)
	love.graphics.setColor(SHADE_COLOUR)
	-- A circle wide enough to reach the corners, cut off at the edges of the icon
	love.graphics.arc("fill", x + width / 2, y + height / 2, width + height, from, to)
	love.graphics.setScissor()
end

return CooldownSweep
