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
---@field _size MissionSize
---@field _squad Squad
---@field _scorer Scorer
---@field _audio Audio
---@field _onMissionEnd fun(stopsPlayed: integer)
---@field _onMissionDone fun()
---@field _stopsPlayed integer Supply stops included
local MissionFlow = class()

---@param sceneManager SceneManager
---@param plan MissionPlan
---@param seed integer The one the map was made from
---@param squad Squad
---@param scorer Scorer
---@param audio Audio
---@param onMissionEnd fun(stopsPlayed: integer) Called as the mission ends, before its summary
---@param onMissionDone fun() Called when the player is done with the mission summary
---@return MissionFlow
function MissionFlow.new(sceneManager, plan, seed, squad, scorer, audio, onMissionEnd, onMissionDone)
	local self = setmetatable({
		_sceneManager = sceneManager,
		_map = plan.map,
		_size = plan.size,
		_seed = seed,
		_squad = squad,
		_scorer = scorer,
		_audio = audio,
		_onMissionEnd = onMissionEnd,
		_onMissionDone = onMissionDone,
		_stopsPlayed = 0,
	}, MissionFlow)
	return self --[[@as MissionFlow]]
end

--- A mission of a single incident goes straight to it, and any other to its map
---@param self MissionFlow
function MissionFlow:begin()
	local floors = self._map:getFloors()
	if #floors > 2 then
		self:showMap()
		return
	end

	local stop = floors[2][1]
	self._map:moveTo(stop.id)
	self:_enterStop(stop)
end

---@param self MissionFlow
function MissionFlow:showMap()
	Log.debug("Showing the map")
	self._sceneManager:load(MissionMapScene.new(self._map, self._squad, self._audio, function(stop)
		self:_enterStop(stop)
	end))
end

--- A supply stop restores the squad and stays on the map. Any other stop is an incident. The mission ends
--- with the last stop, or once the squad is down. It is failed if the squad is down, or if it was a
--- single incident and that was lost.
---@param self MissionFlow
---@param stop MissionStop
function MissionFlow:_enterStop(stop)
	Log.info("Entered stop", { id = stop.id, type = stop.type })
	self._stopsPlayed = self._stopsPlayed + 1
	if stop.type == "supply" then
		self._squad:restore()
		return
	end

	local random = Random.new(Random.derive(self._seed, stop.id)):asFunction()
	self._sceneManager:load(IncidentScene.new(stop.type, random, self._size, self._squad, self._audio, function(outcome, events)
		self._map:finishCurrentStop(outcome)
		self._scorer:record(events)

		local down = self._squad:isDown()
		if down or #stop.connections == 0 then
			local completed = not down and (#self._map:getFloors() > 2 or outcome == "won")
			Log.info("Mission ended", {
				completed = completed,
				points = self._scorer:getPoints(),
				civiliansSaved = self._scorer:getCiviliansSaved(),
				villainsDefeated = self._scorer:getVillainsDefeated(),
			})
			self._onMissionEnd(self._stopsPlayed)
			self._sceneManager:load(SummaryScene.new(completed, self._scorer, self._audio, self._onMissionDone))
		else
			self:showMap()
		end
	end))
end

return MissionFlow
