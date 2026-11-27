local Constants = require("constants")
local SceneManager = require("core.scene_manager")
local GameScene = require("game.scenes.game_scene")

---@type SceneManager
local sceneManager = SceneManager:new()

function love.load(args)
	love.window.setMode(Constants.WINDOW_WIDTH, Constants.WINDOW_HEIGHT)
	love.graphics.setDefaultFilter("nearest", "nearest", 0) -- Set filter to nearest neighbors

	sceneManager:load(GameScene:new())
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
