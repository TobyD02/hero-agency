local class = require("core.class")
local look = require("game.config.look")
local stakes = require("game.config.stakes")
local PanelFrame = require("game.agency.panel_frame")
local GameTime = require("game.agency.game_time")

--- How the world, the agency and its heroes stand
---@class StandingsPanel
---@field _bounds Rect
---@field _campaign Campaign
local StandingsPanel = class()

local LINE_HEIGHT = 20
--- Where the heroes are listed, to the right of the numbers
local HEROES_LEFT = 160

---@param bounds Rect
---@param campaign Campaign
---@return StandingsPanel
function StandingsPanel.new(bounds, campaign)
	local self = setmetatable({ _bounds = bounds, _campaign = campaign }, StandingsPanel)
	return self --[[@as StandingsPanel]]
end

---@param self StandingsPanel
---@param bounds Rect
function StandingsPanel:setBounds(bounds)
	self._bounds = bounds
end

--- What a hero who is not injured has left
---@param shares { health: number, focus: number }
---@return string
function StandingsPanel.describeCondition(shares)
	if shares.health >= 1 and shares.focus >= 1 then
		return "ready"
	end

	return string.format("health %d%%, Focus %d%%", shares.health * 100, shares.focus * 100)
end

---@param self StandingsPanel
function StandingsPanel:draw()
	local x, y = PanelFrame.draw(self._bounds, "Standings")
	local standings = self._campaign:getStandings()
	local lines = {
		"Hope " .. standings:getHope() .. " of " .. stakes.mostHope,
		"Chaos " .. standings:getChaos() .. " of " .. stakes.mostChaos,
		"Money " .. standings:getMoney(),
	}
	love.graphics.setColor(look.textColour)
	for index, line in ipairs(lines) do
		love.graphics.print(line, x, y + (index - 1) * LINE_HEIGHT)
	end

	for index, person in ipairs(self._campaign:getPlayerPeople()) do
		local left = self._campaign:getInjuryLeft(person)
		local state = StandingsPanel.describeCondition(self._campaign:getCondition(person))
		love.graphics.setColor(look.textColour)
		if left > 0 then
			state = "injured, " .. GameTime.length(left)
			love.graphics.setColor(look.dangerColour)
		end
		local name = person.firstName .. " " .. person.lastName
		love.graphics.print(name .. ": " .. state, x + HEROES_LEFT, y + (index - 1) * LINE_HEIGHT)
	end
end

return StandingsPanel
