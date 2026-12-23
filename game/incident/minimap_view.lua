local look = require("game.config.look")

--- Draws a minimap, in UI coordinates
local MinimapView = {}

local BACKGROUND_COLOUR = { 0, 0, 0, 0.75 }
local BORDER_COLOUR = { 0.5, 0.5, 0.55 }
--- Brighter than the map's own, which would be lost at this size
local FLOOR_COLOUR = { 0.42, 0.42, 0.47 }
local WALL_COLOUR = { 0.72, 0.67, 0.62 }
local DIM_FLOOR_COLOUR = { 0.22, 0.22, 0.25 }
local DIM_WALL_COLOUR = { 0.4, 0.37, 0.35 }
---@type table<MinimapMarkKind, Colour>
local MARK_COLOURS = { hero = look.highlightColour, villain = look.dangerColour, civilian = { 0.4, 0.85, 1 } }
local DOWNED_SHADE = 0.45
local OUTLINE_COLOUR = { 1, 1, 1, 0.7 }
--- The smallest a mark is drawn, however small the tiles
local MARK_RADIUS = 2.5
local SELECTED_RING = 2

---@param minimap Minimap
local function drawTiles(minimap)
	local scale = minimap:getScale()
	for _, run in ipairs(minimap:getRuns()) do
		local x, y = minimap:toBox(run.x - 0.5, run.y - 0.5)
		if run.wall then
			love.graphics.setColor(run.lit and WALL_COLOUR or DIM_WALL_COLOUR)
		else
			love.graphics.setColor(run.lit and FLOOR_COLOUR or DIM_FLOOR_COLOUR)
		end
		love.graphics.rectangle("fill", x, y, run.length * scale, scale)
	end
end

---@param minimap Minimap
local function drawMarks(minimap)
	local radius = math.max(MARK_RADIUS, minimap:getScale() / 2)
	for _, mark in ipairs(minimap:getMarks()) do
		local x, y = minimap:toBox(mark.x, mark.y)
		local red, green, blue = unpack(MARK_COLOURS[mark.kind])
		local shade = mark.down and DOWNED_SHADE or 1
		love.graphics.setColor(red * shade, green * shade, blue * shade)
		love.graphics.circle("fill", x, y, radius)
		if mark.selected then
			love.graphics.setColor(look.textColour)
			love.graphics.circle("line", x, y, radius + SELECTED_RING)
		end
	end
end

---@param minimap Minimap
---@param left number What the camera shows, in tiles, as are the rest
---@param top number
---@param right number
---@param bottom number
function MinimapView.draw(minimap, left, top, right, bottom)
	local x, y, width, height = minimap.getBounds():getValues()
	love.graphics.setColor(BACKGROUND_COLOUR)
	love.graphics.rectangle("fill", x, y, width, height)

	drawTiles(minimap)
	drawMarks(minimap)

	love.graphics.setColor(OUTLINE_COLOUR)
	local outlineX, outlineY, outlineWidth, outlineHeight = minimap:getOutline(left, top, right, bottom):getValues()
	love.graphics.rectangle("line", outlineX, outlineY, outlineWidth, outlineHeight)
	love.graphics.setColor(BORDER_COLOUR)
	love.graphics.rectangle("line", x, y, width, height)
end

return MinimapView
