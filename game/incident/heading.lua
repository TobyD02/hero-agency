local look = require("game.config.look")
local Scorer = require("game.scorer")

--- The words along the top of an incident, in UI coordinates: what it is, and how it stands
local Heading = {}

local TITLE_TOP = 20
local STATUS_TOP = 34
local TIME_LEFT_TOP = 48
---@type table<IncidentOutcome, string>
local OUTCOME_TEXT = { won = "Victory", lost = "Defeat" }

---@param incident Incident
---@param stopType MissionStopType
---@param width number What the words are centred in
function Heading.draw(incident, stopType, width)
	love.graphics.setColor(look.textColour)
	love.graphics.printf("Incident: " .. stopType, 0, TITLE_TOP, width, "center")

	local outcome = incident:getOutcome()
	local time = incident:getClock():isPaused() and "Paused" or incident:getClock():isSlowed() and "Slow" or ""
	local status = outcome and OUTCOME_TEXT[outcome] or time
	local saved, total = incident:getRescueResult()
	if saved and total then
		status = status .. " - " .. Scorer.rate(saved, total).label .. " (" .. saved .. " of " .. total .. " saved)"
	end
	love.graphics.printf(status, 0, STATUS_TOP, width, "center")
	local timeLeft = incident:getTimeLeft()
	if timeLeft then
		love.graphics.printf("Time left: " .. math.ceil(timeLeft), 0, TIME_LEFT_TOP, width, "center")
	end
end

return Heading
