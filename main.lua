--- LuaLS reports the LOVE callbacks as redefining the library stubs.
---@diagnostic disable: duplicate-set-field

local Constants = require("constants")
local SceneManager = require("core.scene_manager")
local EncounterMapScene = require("game.scenes.encounter_map_scene")
---@diagnostic disable-next-line: unused-local -- kept for switching scenes below
local EncounterRoomScene = require("game.scenes.encounter_stage_scene")

local sceneManager = SceneManager.new()

function love.load()
	love.window.setMode(Constants.WINDOW_WIDTH, Constants.WINDOW_HEIGHT)
	love.graphics.setDefaultFilter("nearest", "nearest", 0) -- Set filter to nearest neighbors

	sceneManager:load(EncounterMapScene.new())
	-- sceneManager:load(EncounterRoomScene.new())
end

function love.draw()
	sceneManager:draw()
end

---@param dt number
function love.update(dt)
	sceneManager:update(dt)
end

---@param x number
---@param y number
function love.wheelmoved(x, y)
	sceneManager:wheelmoved(x, y)
end
