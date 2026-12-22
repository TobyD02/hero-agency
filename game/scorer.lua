local class = require("core.class")
local Log = require("core.log")
local config = require("game.config.score")
local growth = require("game.config.growth")

--- A fact an incident reports
---@alias IncidentEvent
---| { type: "villain_defeated" }
---| { type: "civilian_saved" }
---| { type: "rescue_finished", saved: integer, total: integer } Only with the squad still up

--- Turns the events of a mission's incidents into its results. Experience is counted apart from the
--- points, as a rescue's rating earns none.
---@class Scorer
---@field _points integer
---@field _civiliansSaved integer
---@field _villainsDefeated integer
---@field _experience integer
---@field _latestExperience integer What the last incident recorded gave of it
local Scorer = class()

---@return Scorer
function Scorer.new()
	local self = setmetatable({ _points = 0, _civiliansSaved = 0, _villainsDefeated = 0, _experience = 0, _latestExperience = 0 }, Scorer)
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
	local before = self._experience
	for _, event in ipairs(events) do
		if event.type == "villain_defeated" then
			self._villainsDefeated = self._villainsDefeated + 1
			self._points = self._points + config.villainPoints
			self._experience = self._experience + growth.villainExperience
		elseif event.type == "civilian_saved" then
			self._civiliansSaved = self._civiliansSaved + 1
			self._points = self._points + config.civilianPoints
			self._experience = self._experience + growth.civilianExperience
		elseif event.type == "rescue_finished" then
			self._points = self._points + Scorer.rate(event.saved, event.total).bonus
		end
	end
	self._latestExperience = self._experience - before
	Log.debug("Score", { points = self._points, experience = self._experience })
end

---@param self Scorer
---@return integer
function Scorer:getPoints()
	return self._points
end

--- The experience to share. A failed mission loses what the incident that lost it gave, and keeps
--- part of the rest.
---@param self Scorer
---@param completed boolean
---@return integer
function Scorer:getExperience(completed)
	if completed then
		return self._experience
	end

	return math.floor((self._experience - self._latestExperience) * growth.failedExperienceShare)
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
