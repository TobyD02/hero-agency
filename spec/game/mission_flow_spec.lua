local MissionFlow = require("game.mission_flow")
local MissionMap = require("game.mission_map.mission_map")
local MissionMapScene = require("game.scenes.mission_map_scene")
local IncidentScene = require("game.scenes.incident_scene")
local SceneManager = require("core.scene_manager")
local testHeroes = require("spec.heroes")
local Scorer = require("game.scorer")
local Random = require("core.random")
local config = require("game.config.mission")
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

local SEED = 1

---@param map MissionMap
---@param squad Squad
---@param scorer Scorer?
---@param onMissionEnd fun(stopsPlayed: integer)?
---@return MissionFlow
local function newFlow(map, squad, scorer, onMissionEnd)
	local plan = { map = map, size = config.difficulties[1] }
	local ignore = function() end
	return MissionFlow.new(
		newSceneManager(),
		plan,
		SEED,
		squad,
		scorer or Scorer.new(),
		audio,
		onMissionEnd or ignore,
		ignore
	)
end

---@param map MissionMap
---@param squad Squad
---@param scorer Scorer?
local function showMap(map, squad, scorer)
	newFlow(map, squad, scorer):showMap()
end

describe("MissionFlow", function()
	local enterStop, finishIncident, layoutRandom, shownMap, incidentCount, summaryCompleted
	local stubs

	before_each(function()
		incidentCount, summaryCompleted = 0, nil
		-- The real scenes need LÖVE once entered, so only their callbacks are kept
		stubs = {
			stub(SceneManager, "load"),
			stub(MissionMapScene, "new", function(map, _, _, onStopEntered)
				shownMap, enterStop = map, onStopEntered
			end),
			stub(IncidentScene, "new", function(_, random, _, _, _, onFinished)
				layoutRandom, finishIncident = random, onFinished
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
		showMap(map, testHeroes.squad(2))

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

	it("gives each stop the same random numbers for the same seed, whatever was played before", function()
		---@param ids integer[] Stops entered in this order
		---@return table<integer, integer> The first number given to each stop's layout
		local function firstRolls(ids)
			showMap(MissionMap.new(8, math.random), testHeroes.squad(1))
			local rolls = {}
			for _, id in ipairs(ids) do
				enterStop(MissionStop.new(id, "combat", {}))
				rolls[id] = layoutRandom(1, 1000000)
			end
			return rolls
		end

		local forwards = firstRolls({ 2, 3 })

		assert.are.same(forwards, firstRolls({ 3, 2 }))
		assert.are_not.equal(forwards[2], forwards[3])
	end)

	it("restores the squad at a supply stop without starting an incident", function()
		local squad = testHeroes.squad(1)
		squad:getMembers()[1].health = 0
		math.randomseed(1)
		showMap(MissionMap.new(8, math.random), squad)

		enterStop(MissionStop.new(1, "supply", {}))

		assert.are.equal(100, squad:getMembers()[1].health)
		assert.are.equal(0, incidentCount)
	end)

	it("scores each incident and shows the summary after the boss", function()
		local scorer = Scorer.new()
		showMap(MissionMap.new(8, math.random), testHeroes.squad(1), scorer)

		enterStop(MissionStop.new(1, "combat", { 2 }))
		finishIncident("won", { { type = "villain_defeated" } })
		assert.is_nil(summaryCompleted)

		enterStop(MissionStop.new(2, "boss", {}))
		finishIncident("won", { { type = "villain_defeated" } })

		assert.is_true(summaryCompleted)
		assert.are.equal(2, scorer:getVillainsDefeated())
	end)

	it("shows the mission as failed once the squad is down", function()
		local squad = testHeroes.squad(1)
		showMap(MissionMap.new(8, math.random), squad)

		enterStop(MissionStop.new(1, "combat", {}))
		squad:getMembers()[1].health = 0
		finishIncident("lost", {})

		assert.is_false(summaryCompleted)
	end)

	it("goes straight to a single incident, and fails the mission if that is lost", function()
		for _, outcome in ipairs({ "won", "lost" }) do
			local played
			local map = MissionMap.new(2, Random.new(1):asFunction(), "rescue")
			newFlow(map, testHeroes.squad(1), nil, function(stopsPlayed)
				played = stopsPlayed
			end):begin()

			assert.are.equal("rescue", map:getCurrentStop().type)
			assert.is_nil(played)
			finishIncident(outcome, {})

			assert.are.equal(1, played)
			assert.are.equal(outcome == "won", summaryCompleted)
		end
	end)

	it("counts every stop played, supply stops included, and ends at a last stop that is no boss", function()
		local played
		local flow = newFlow(MissionMap.new(4, math.random), testHeroes.squad(1), nil, function(stopsPlayed)
			played = stopsPlayed
		end)
		flow:begin()

		enterStop(MissionStop.new(1, "supply", {}))
		enterStop(MissionStop.new(2, "combat", { 3 }))
		finishIncident("lost", {})
		assert.is_nil(played)

		enterStop(MissionStop.new(3, "combat", {}))
		finishIncident("lost", {})

		assert.are.equal(3, played)
		assert.is_true(summaryCompleted)
	end)
end)
