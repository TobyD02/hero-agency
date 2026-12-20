local MissionFlow = require("game.mission_flow")
local MissionMap = require("game.mission_map.mission_map")
local MissionMapScene = require("game.scenes.mission_map_scene")
local IncidentScene = require("game.scenes.incident_scene")
local SceneManager = require("core.scene_manager")

describe("MissionFlow", function()
	local enterStop, finishIncident, shownMap
	local stubs

	before_each(function()
		-- The real scenes need LÖVE once entered, so only their callbacks are kept
		stubs = {
			stub(SceneManager, "load"),
			stub(MissionMapScene, "new", function(map, onStopEntered)
				shownMap, enterStop = map, onStopEntered
			end),
			stub(IncidentScene, "new", function(_, onFinished)
				finishIncident = onFinished
			end),
		}
	end)

	after_each(function()
		for _, stubbed in ipairs(stubs) do
			stubbed:revert()
		end
	end)

	it("returns from an incident to the same map with the outcome recorded", function()
		math.randomseed(1)
		local map = MissionMap.new(8, math.random)
		MissionFlow.new(SceneManager.new(), map):showMap()

		for _, outcome in ipairs({ "won", "lost" }) do
			local nextId = map:getCurrentStop().connections[1]
			assert.is_true(map:moveTo(nextId))
			local stop = map:getStop(nextId)

			enterStop(stop)
			finishIncident(outcome)

			assert.are.equal(outcome, stop.outcome)
			assert.are.equal(map, shownMap)
			assert.are.equal(stop, map:getCurrentStop())
		end
	end)
end)
