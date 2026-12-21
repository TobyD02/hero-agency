local class = require("core.class")
local Log = require("core.log")
local config = require("game.config.score")

--- A fact an incident reports
---@alias IncidentEvent
---| { type: "villain_defeated" }
---| { type: "civilian_saved" }
---| { type: "rescue_finished", saved: integer, total: integer } Only with the squad still up

--- Turns the events of a mission's incidents into its results
---@class Scorer
---@field _points integer
---@field _civiliansSaved integer
---@field _villainsDefeated integer
local Scorer = class()

---@return Scorer
function Scorer.new()
	local self = setmetatable({ _points = 0, _civiliansSaved = 0, _villainsDefeated = 0 }, Scorer)
	return self --[[@as Scorer]]
end

--- The rating of a rescue by how many of its civilians were saved
---@param saved integer
---@param total integer More than 0
---@return RescueRating
function Scorer.rate(saved, total)
	for _, rating in ipairs(config.rescueRatings) do
		if saved / total >= rating.share then
			return rating
		end
	end

	error("no rescue rating covers a share of " .. saved / total)
end

---@param self Scorer
---@param events IncidentEvent[]
function Scorer:record(events)
	for _, event in ipairs(events) do
		if event.type == "villain_defeated" then
			self._villainsDefeated = self._villainsDefeated + 1
			self._points = self._points + config.villainPoints
		elseif event.type == "civilian_saved" then
			self._civiliansSaved = self._civiliansSaved + 1
			self._points = self._points + config.civilianPoints
		elseif event.type == "rescue_finished" then
			self._points = self._points + Scorer.rate(event.saved, event.total).bonus
		end
	end
	Log.debug("Score", { points = self._points })
end

---@param self Scorer
---@return integer
function Scorer:getPoints()
	return self._points
end

---@param self Scorer
---@return integer
function Scorer:getCiviliansSaved()
	return self._civiliansSaved
end

---@param self Scorer
---@return integer
function Scorer:getVillainsDefeated()
	return self._villainsDefeated
end

return Scorer
