local class = require("core.class")
local Log = require("core.log")
local Random = require("core.random")
local MissionMapScene = require("game.scenes.mission_map_scene")
local IncidentScene = require("game.scenes.incident_scene")
local SummaryScene = require("game.scenes.summary_scene")

--- Switches between the scenes of one mission, keeping the map, squad and score between them
---@class MissionFlow
---@field _sceneManager SceneManager
---@field _map MissionMap
---@field _seed integer The mission's, which each stop's own seed is made from
---@field _squad Squad
---@field _scorer Scorer
---@field _audio Audio
---@field _onMissionDone fun()
local MissionFlow = class()

---@param sceneManager SceneManager
---@param map MissionMap
---@param seed integer The one the map was made from
---@param squad Squad
---@param scorer Scorer
---@param audio Audio
---@param onMissionDone fun() Called when the player is done with the mission summary
---@return MissionFlow
function MissionFlow.new(sceneManager, map, seed, squad, scorer, audio, onMissionDone)
	local self = setmetatable({
		_sceneManager = sceneManager,
		_map = map,
		_seed = seed,
		_squad = squad,
		_scorer = scorer,
		_audio = audio,
		_onMissionDone = onMissionDone,
	}, MissionFlow)
	return self --[[@as MissionFlow]]
end

---@param self MissionFlow
function MissionFlow:showMap()
	Log.debug("Showing the map")
	self._sceneManager:load(MissionMapScene.new(self._map, self._squad, self._audio, function(stop)
		self:_enterStop(stop)
	end))
end

--- A supply stop restores the squad and stays on the map. Any other stop is an incident. The mission ends
--- with the boss incident, or once the squad is down.
---@param self MissionFlow
---@param stop MissionStop
function MissionFlow:_enterStop(stop)
	Log.info("Entered stop", { id = stop.id, type = stop.type })
	if stop.type == "supply" then
		self._squad:restore()
		return
	end

	local random = Random.new(Random.derive(self._seed, stop.id)):asFunction()
	self._sceneManager:load(IncidentScene.new(stop.type, random, self._squad, self._audio, function(outcome, events)
		self._map:finishCurrentStop(outcome)
		self._scorer:record(events)

		local down = self._squad:isDown()
		if down or stop.type == "boss" then
			Log.info("Mission ended", {
				completed = not down,
				points = self._scorer:getPoints(),
				civiliansSaved = self._scorer:getCiviliansSaved(),
				villainsDefeated = self._scorer:getVillainsDefeated(),
			})
			self._sceneManager:load(SummaryScene.new(not down, self._scorer, self._audio, self._onMissionDone))
		else
			self:showMap()
		end
	end))
end

return MissionFlow
