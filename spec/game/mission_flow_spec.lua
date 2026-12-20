local MissionFlow = require("game.mission_flow")
local MissionMap = require("game.mission_map.mission_map")
local MissionMapScene = require("game.scenes.mission_map_scene")
local IncidentScene = require("game.scenes.incident_scene")
local SceneManager = require("core.scene_manager")
local Squad = require("game.squad")
local Input = require("core.input.input")
local MissionStop = require("game.mission_map.mission_stop")

---@return SceneManager
local function newSceneManager()
	-- Loading is stubbed, so the input is never used
	return SceneManager.new(Input.new({}, function()
		return false
	end))
end

describe("MissionFlow", function()
	local enterStop, finishIncident, shownMap, incidentCount
	local stubs

	before_each(function()
		incidentCount = 0
		-- The real scenes need LÖVE once entered, so only their callbacks are kept
		stubs = {
			stub(SceneManager, "load"),
			stub(MissionMapScene, "new", function(map, _, onStopEntered)
				shownMap, enterStop = map, onStopEntered
			end),
			stub(IncidentScene, "new", function(_, _, onFinished)
				finishIncident = onFinished
				incidentCount = incidentCount + 1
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
		MissionFlow.new(newSceneManager(), map, Squad.new(2)):showMap()

		for _, outcome in ipairs({ "won", "lost" }) do
			local nextId = map:getCurrentStop().connections[1]
			assert.is_true(map:moveTo(nextId))
			local stop = map:getStop(nextId)

			-- A supply stop would have no incident
			stop.type = "combat"
			enterStop(stop)
			finishIncident(outcome)

			assert.are.equal(outcome, stop.outcome)
			assert.are.equal(map, shownMap)
			assert.are.equal(stop, map:getCurrentStop())
		end
	end)

	it("restores the squad at a supply stop without starting an incident", function()
		local squad = Squad.new(1)
		squad:getMembers()[1].health = 0
		math.randomseed(1)
		MissionFlow.new(newSceneManager(), MissionMap.new(8, math.random), squad):showMap()

		enterStop(MissionStop.new(1, "supply", {}))

		assert.are.equal(100, squad:getMembers()[1].health)
		assert.are.equal(0, incidentCount)
	end)
end)
