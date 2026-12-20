local class = require("core.class")
local MissionMapScene = require("game.scenes.mission_map_scene")
local IncidentScene = require("game.scenes.incident_scene")

--- Switches between the mission map and the incidents on it, keeping the map between them
---@class MissionFlow
---@field _sceneManager SceneManager
---@field _map MissionMap
local MissionFlow = class()

---@param sceneManager SceneManager
---@param map MissionMap
---@return MissionFlow
function MissionFlow.new(sceneManager, map)
	local self = setmetatable({ _sceneManager = sceneManager, _map = map }, MissionFlow)
	return self --[[@as MissionFlow]]
end

---@param self MissionFlow
function MissionFlow:showMap()
	self._sceneManager:load(MissionMapScene.new(self._map, function(stop)
		self:_startIncident(stop)
	end))
end

---@param self MissionFlow
---@param stop MissionStop
function MissionFlow:_startIncident(stop)
	self._sceneManager:load(IncidentScene.new(stop.type, function(outcome)
		self._map:finishCurrentStop(outcome)
		self:showMap()
	end))
end

return MissionFlow
