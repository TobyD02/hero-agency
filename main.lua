local Constants = require("constants")
local SceneManager = require("core.scene_manager")
local EncounterMapScene = require("game.scenes.encounter_map_scene")
local EncounterRoomScene = require("game.scenes.encounter_stage_scene")

---@type SceneManager
local sceneManager = SceneManager:new()

function love.load(args)
	love.window.setMode(Constants.WINDOW_WIDTH, Constants.WINDOW_HEIGHT)
	love.graphics.setDefaultFilter("nearest", "nearest", 0) -- Set filter to nearest neighbors

	sceneManager:load(EncounterMapScene:new())
	-- sceneManager:load(EncounterRoomScene:new())
end

function love.draw()
	sceneManager:draw()
end

function love.update(dt)
	sceneManager:update(dt)
end

function love.wheelmoved(x, y)
	sceneManager:wheelmoved(x, y)
end
