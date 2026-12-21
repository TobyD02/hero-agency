local MissionFlow = require("game.mission_flow")
local MissionMap = require("game.mission_map.mission_map")
local MissionMapScene = require("game.scenes.mission_map_scene")
local IncidentScene = require("game.scenes.incident_scene")
local SceneManager = require("core.scene_manager")
local Squad = require("game.squad")
local Scorer = require("game.scorer")
local SummaryScene = require("game.scenes.summary_scene")
local Input = require("core.input.input")
local MissionStop = require("game.mission_map.mission_stop")

---@return SceneManager
local function newSceneManager()
	-- Loading is stubbed, so the input is never used
	local input = Input.new({}, function()
		return false
	end)
	return SceneManager.new(input)
end

--- The scenes are stubbed, so no sound is played
---@type any Not a whole Audio
local audio = {}

---@param map MissionMap
---@param squad Squad
---@param scorer Scorer?
local function showMap(map, squad, scorer)
	MissionFlow.new(newSceneManager(), map, squad, scorer or Scorer.new(), audio, function() end):showMap()
end

describe("MissionFlow", function()
	local enterStop, finishIncident, shownMap, incidentCount, summaryCompleted
	local stubs

	before_each(function()
		incidentCount, summaryCompleted = 0, nil
		-- The real scenes need LÖVE once entered, so only their callbacks are kept
		stubs = {
			stub(SceneManager, "load"),
			stub(MissionMapScene, "new", function(map, _, _, onStopEntered)
				shownMap, enterStop = map, onStopEntered
			end),
			stub(IncidentScene, "new", function(_, _, _, onFinished)
				finishIncident = onFinished
				incidentCount = incidentCount + 1
			end),
			stub(SummaryScene, "new", function(completed)
				summaryCompleted = completed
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
		showMap(map, Squad.new(2))

		for _, outcome in ipairs({ "won", "lost" }) do
			local nextId = map:getCurrentStop().connections[1]
			assert.is_true(map:moveTo(nextId))
			local stop = map:getStop(nextId)

			-- A supply stop would have no incident
			stop.type = "combat"
			enterStop(stop)
			finishIncident(outcome, {})

			assert.are.equal(outcome, stop.outcome)
			assert.are.equal(map, shownMap)
			assert.are.equal(stop, map:getCurrentStop())
		end
	end)

	it("restores the squad at a supply stop without starting an incident", function()
		local squad = Squad.new(1)
		squad:getMembers()[1].health = 0
		math.randomseed(1)
		showMap(MissionMap.new(8, math.random), squad)

		enterStop(MissionStop.new(1, "supply", {}))

		assert.are.equal(100, squad:getMembers()[1].health)
		assert.are.equal(0, incidentCount)
	end)

	it("scores each incident and shows the summary after the boss", function()
		local scorer = Scorer.new()
		showMap(MissionMap.new(8, math.random), Squad.new(1), scorer)

		enterStop(MissionStop.new(1, "combat", {}))
		finishIncident("won", { { type = "villain_defeated" } })
		assert.is_nil(summaryCompleted)

		enterStop(MissionStop.new(2, "boss", {}))
		finishIncident("won", { { type = "villain_defeated" } })

		assert.is_true(summaryCompleted)
		assert.are.equal(2, scorer:getVillainsDefeated())
	end)

	it("shows the mission as failed once the squad is down", function()
		local squad = Squad.new(1)
		showMap(MissionMap.new(8, math.random), squad)

		enterStop(MissionStop.new(1, "combat", {}))
		squad:getMembers()[1].health = 0
		finishIncident("lost", {})

		assert.is_false(summaryCompleted)
	end)
end)
