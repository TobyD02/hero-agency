local class = require("core.class")
local look = require("game.config.look")
local stakes = require("game.config.stakes")
local PanelFrame = require("game.agency.panel_frame")
local PersonState = require("game.team.person_state")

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

---@param self StandingsPanel
function StandingsPanel:draw()
	local x, y = PanelFrame.draw(self._bounds, "Standings")
	local standings = self._campaign:getStandings()
	local lines = {
		"Hope " .. standings:getHope() .. " of " .. stakes.mostHope,
		"Chaos " .. standings:getChaos() .. " of " .. stakes.mostChaos,
		"Money " .. standings:getMoney(),
		"Building: " .. self._campaign:getHeadquarters():getBuildingName(),
	}
	love.graphics.setColor(look.textColour)
	for index, line in ipairs(lines) do
		love.graphics.print(line, x, y + (index - 1) * LINE_HEIGHT)
	end

	local people = self._campaign:getPlayerPeople()
	local _, top, _, height = self._bounds:getValues()
	local room = math.floor((top + height - y) / LINE_HEIGHT)
	-- With more than fit, the last line says how many are left out
	local listed = #people <= room and #people or math.max(0, room - 1)
	for index = 1, listed do
		local person = people[index]
		local state, colour = PersonState.describe(self._campaign, person)
		local name = person.firstName .. " " .. person.lastName
		love.graphics.setColor(colour)
		love.graphics.print(name .. ": " .. state, x + HEROES_LEFT, y + (index - 1) * LINE_HEIGHT)
	end
	if listed < #people then
		love.graphics.setColor(look.textColour)
		love.graphics.print("and " .. #people - listed .. " more", x + HEROES_LEFT, y + listed * LINE_HEIGHT)
	end
end

return StandingsPanel
