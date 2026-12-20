local class = require("core.class")
local MissionMapScene = require("game.scenes.mission_map_scene")
local IncidentScene = require("game.scenes.incident_scene")

--- Switches between the mission map and the incidents on it, keeping the map and squad between them
---@class MissionFlow
---@field _sceneManager SceneManager
---@field _map MissionMap
---@field _squad Squad
local MissionFlow = class()

---@param sceneManager SceneManager
---@param map MissionMap
---@param squad Squad
---@return MissionFlow
function MissionFlow.new(sceneManager, map, squad)
	local self = setmetatable({ _sceneManager = sceneManager, _map = map, _squad = squad }, MissionFlow)
	return self --[[@as MissionFlow]]
end

---@param self MissionFlow
function MissionFlow:showMap()
	self._sceneManager:load(MissionMapScene.new(self._map, self._squad, function(stop)
		self:_enterStop(stop)
	end))
end

--- A supply stop restores the squad and stays on the map. Any other stop is an incident.
---@param self MissionFlow
---@param stop MissionStop
function MissionFlow:_enterStop(stop)
	if stop.type == "supply" then
		self._squad:restore()
		return
	end

	self._sceneManager:load(IncidentScene.new(stop.type, self._squad, function(outcome)
		self._map:finishCurrentStop(outcome)
		self:showMap()
	end))
end

return MissionFlow
