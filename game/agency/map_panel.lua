local class = require("core.class")
local look = require("game.config.look")
local PanelFrame = require("game.agency.panel_frame")
local CallColour = require("game.agency.call_colour")
local MapArt = require("game.agency.map_art")

--- The map of the area, with the open calls as dots on it
---@class MapPanel
---@field _area AreaMap
---@field _bounds Rect The whole panel
---@field _picture love.Canvas? The map drawn, until it has to be again
---@field _picturePixels number? The pixels to a UI unit it was drawn at
---@field _left number Where the map is drawn, once fitted into the panel
---@field _top number
---@field _scale number
local MapPanel = class()

local HALO = { 0, 0, 0, 0.5 }
local HALO_WIDTH = 3.5
--- Smooths the edges of the map's picture
local PICTURE_SAMPLES = 8
local MAP_MARGIN = 8
--- A dot's radius is the base plus this for each point of difficulty
local DOT_BASE_RADIUS = 5
local DOT_RADIUS_PER_DIFFICULTY = 2.5
--- The outline is thick when a call is new and thins to this as time runs out
local OUTLINE_NEW = 3
local OUTLINE_OLD = 1
--- Added to a dot's radius when picking, to make the small ones easier to hit
local PICK_SLACK = 4

---@param area AreaMap
---@param bounds Rect
---@return MapPanel
function MapPanel.new(area, bounds)
	local self = setmetatable({ _area = area }, MapPanel) --[[@as MapPanel]]
	self:setBounds(bounds)
	return self
end

--- Changes the map shown, which is nothing if it is shown already
---@param self MapPanel
---@param area AreaMap
function MapPanel:setArea(area)
	if area == self._area then
		return
	end
	self._area = area
	self:setBounds(self._bounds)
end

--- Fits the map into the panel, below its title and as big as it can be with its shape kept
---@param self MapPanel
---@param bounds Rect
function MapPanel:setBounds(bounds)
	self._bounds = bounds
	self:_forgetPicture()
	local x, y, width, height = bounds:getValues()
	local availableWidth = width - MAP_MARGIN * 2
	local availableHeight = height - PanelFrame.TITLE_HEIGHT - MAP_MARGIN
	self._scale = math.min(availableWidth / self._area.width, availableHeight / self._area.height)
	self._left = x + (width - self._area.width * self._scale) / 2
	self._top = y + PanelFrame.TITLE_HEIGHT + (availableHeight - self._area.height * self._scale) / 2
end

---@param self MapPanel
function MapPanel:_forgetPicture()
	if self._picture then
		self._picture:release()
		self._picture = nil
	end
end

--- The map as a picture, with as many pixels as it covers on screen. Drawing it shape by shape is
--- too slow to do every frame, so it is kept until the map, its bounds or the UI's scale change.
---@param self MapPanel
---@param pixels number To a unit of the UI
---@return love.Canvas
function MapPanel:_getPicture(pixels)
	if self._picture and self._picturePixels == pixels then
		return self._picture
	end

	self:_forgetPicture()
	local scale = self._scale * pixels
	-- Rounded down, or what is drawn past the edges of the map shows as a sliver
	local width, height = math.floor(self._area.width * scale), math.floor(self._area.height * scale)
	local picture = love.graphics.newCanvas(width, height, { msaa = PICTURE_SAMPLES })
	love.graphics.push("all")
	love.graphics.setCanvas(picture)
	love.graphics.origin()
	love.graphics.setScissor()
	love.graphics.scale(scale)
	MapArt.draw(self._area)
	love.graphics.pop()

	self._picture, self._picturePixels = picture, pixels
	return picture
end

---@param self MapPanel
---@return Rect
function MapPanel:getBounds()
	return self._bounds
end

--- Where a spot on the map is in the UI
---@param self MapPanel
---@param x number
---@param y number
---@return number x
---@return number y
function MapPanel:_toPanel(x, y)
	return self._left + x * self._scale, self._top + y * self._scale
end

---@param call Call
---@return number
local function radiusOf(call)
	return DOT_BASE_RADIUS + DOT_RADIUS_PER_DIFFICULTY * call.difficulty
end

--- The call under a point, the newest if dots overlap
---@param self MapPanel
---@param calls Call[]
---@param x number In the UI's coordinates
---@param y number
---@return Call?
function MapPanel:callAt(calls, x, y)
	for index = #calls, 1, -1 do
		local call = calls[index]
		local callX, callY = self:_toPanel(call.x, call.y)
		local reach = radiusOf(call) + PICK_SLACK
		if (x - callX) ^ 2 + (y - callY) ^ 2 <= reach ^ 2 then
			return call
		end
	end
end

---@param self MapPanel
---@param calls Call[]
---@param now number Minutes
---@param selectedId integer?
---@param hoveredId integer?
function MapPanel:draw(calls, now, selectedId, hoveredId)
	PanelFrame.draw(self._bounds, self._area.name)

	-- How many pixels of the screen a unit of the UI covers
	local pixels = love.graphics.transformPoint(1, 0) - love.graphics.transformPoint(0, 0)
	love.graphics.setColor(1, 1, 1)
	love.graphics.draw(self:_getPicture(pixels), self._left, self._top, 0, 1 / pixels)

	for _, call in ipairs(calls) do
		self:_drawCall(call, now, call.id == selectedId, call.id == hoveredId)
	end
end

---@param self MapPanel
---@param call Call
---@param now number
---@param selected boolean
---@param hovered boolean
function MapPanel:_drawCall(call, now, selected, hovered)
	local x, y = self:_toPanel(call.x, call.y)
	local radius = radiusOf(call)
	local left = CallColour.shareLeft(call, now)

	-- A dark halo, to set the dot off from whatever is under it
	love.graphics.setColor(HALO)
	love.graphics.circle("fill", x, y, radius + HALO_WIDTH)
	love.graphics.setColor(CallColour.forShare(left))
	love.graphics.circle("fill", x, y, radius)

	love.graphics.setColor(look.textColour)
	love.graphics.setLineWidth(OUTLINE_OLD + (OUTLINE_NEW - OUTLINE_OLD) * left)
	love.graphics.circle("line", x, y, radius)
	if selected or hovered then
		love.graphics.setColor(look.highlightColour)
		love.graphics.setLineWidth(OUTLINE_OLD)
		love.graphics.circle("line", x, y, radius + PICK_SLACK)
	end
end

return MapPanel
