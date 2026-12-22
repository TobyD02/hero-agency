local class = require("core.class")
local look = require("game.config.look")
local stakes = require("game.config.stakes")
local PanelFrame = require("game.agency.panel_frame")

--- How the world and the agency stand
---@class StandingsPanel
---@field _bounds Rect
---@field _standings Standings
local StandingsPanel = class()

local LINE_HEIGHT = 20

---@param bounds Rect
---@param standings Standings
---@return StandingsPanel
function StandingsPanel.new(bounds, standings)
	local self = setmetatable({ _bounds = bounds, _standings = standings }, StandingsPanel)
	return self --[[@as StandingsPanel]]
end

---@param self StandingsPanel
---@param bounds Rect
function StandingsPanel:setBounds(bounds)
	self._bounds = bounds
end

---@param self StandingsPanel
function StandingsPanel:draw()
	local x, y = PanelFrame.draw(self._bounds, "Standings")
	local standings = self._standings
	local lines = {
		"Hope " .. standings:getHope() .. " of " .. stakes.mostHope,
		"Chaos " .. standings:getChaos() .. " of " .. stakes.mostChaos,
		"Money " .. standings:getMoney(),
	}
	love.graphics.setColor(look.textColour)
	for index, line in ipairs(lines) do
		love.graphics.print(line, x, y + (index - 1) * LINE_HEIGHT)
	end
end

return StandingsPanel
