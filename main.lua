--- LuaLS reports the LOVE callbacks as redefining the library stubs.
---@diagnostic disable: duplicate-set-field

local Constants = require("constants")
local SceneManager = require("core.scene_manager")
local MissionMapScene = require("game.scenes.mission_map_scene")
---@diagnostic disable-next-line: unused-local -- kept for switching scenes below
local IncidentScene = require("game.scenes.incident_scene")

local sceneManager = SceneManager.new()

function love.load()
	love.window.setMode(Constants.WINDOW_WIDTH, Constants.WINDOW_HEIGHT)
	love.graphics.setDefaultFilter("nearest", "nearest", 0) -- Set filter to nearest neighbors

	sceneManager:load(MissionMapScene.new())
	-- sceneManager:load(IncidentScene.new())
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

---@param x number
---@param y number
---@param button number
function love.mousepressed(x, y, button)
	sceneManager:mousepressed(x, y, button)
end

---@param x number
---@param y number
---@param button number
function love.mousereleased(x, y, button)
	sceneManager:mousereleased(x, y, button)
end

---@param x number
---@param y number
---@param dx number
---@param dy number
function love.mousemoved(x, y, dx, dy)
	sceneManager:mousemoved(x, y, dx, dy)
end
