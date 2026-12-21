local class = require("core.class")
local PanelFrame = require("game.agency.panel_frame")

--- A panel of the agency screen that is not built yet, saying what will be in it
---@class MockPanel
---@field _bounds Rect
---@field _title string
---@field _lines string[]
local MockPanel = class()

local LINE_HEIGHT = 20
local MOCK_COLOUR = { 0.6, 0.6, 0.65 }

---@param bounds Rect
---@param title string
---@param lines string[] What it will hold
---@return MockPanel
function MockPanel.new(bounds, title, lines)
	local self = setmetatable({ _bounds = bounds, _title = title, _lines = lines }, MockPanel)
	return self --[[@as MockPanel]]
end

---@param self MockPanel
---@param bounds Rect
function MockPanel:setBounds(bounds)
	self._bounds = bounds
end

---@param self MockPanel
function MockPanel:draw()
	local x, y = PanelFrame.draw(self._bounds, self._title .. " (not built yet)")
	love.graphics.setColor(MOCK_COLOUR)
	for index, line in ipairs(self._lines) do
		love.graphics.print("- " .. line, x, y + (index - 1) * LINE_HEIGHT)
	end
end

return MockPanel
