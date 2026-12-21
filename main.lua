--- LuaLS reports the LOVE callbacks as redefining the library stubs.
---@diagnostic disable: duplicate-set-field

local Constants = require("constants")
local config = require("game.config.mission")
local bindings = require("game.config.bindings")
local debugConfig = require("game.config.debug")
local Log = require("core.log")
local Input = require("core.input.input")
local SceneManager = require("core.scene_manager")
local MissionMap = require("game.mission_map.mission_map")
local MissionFlow = require("game.mission_flow")
local Squad = require("game.squad")
local Scorer = require("game.scorer")

local sceneManager = SceneManager.new(Input.new(bindings, love.keyboard.isDown))

local function startMission()
	Log.info("Mission started", { squadSize = config.squadSize, floors = config.mapFloors })
	local map = MissionMap.new(config.mapFloors, love.math.random)
	MissionFlow.new(sceneManager, map, Squad.new(config.squadSize), Scorer.new(), startMission):showMap()
end

function love.load()
	io.stdout:setvbuf("line") -- Logs appear as they happen, even when piped
	Log.configure({ level = debugConfig.logLevel, output = print })

	love.window.setMode(Constants.WINDOW_WIDTH, Constants.WINDOW_HEIGHT)
	love.graphics.setDefaultFilter("nearest", "nearest", 0) -- Set filter to nearest neighbors

	startMission()
end

function love.draw()
	sceneManager:draw()
end

---@param dt number
function love.update(dt)
	sceneManager:update(dt)
end

---@param key string
function love.keypressed(key)
	sceneManager:keypressed(key)
end

---@param x number
---@param y number
function love.wheelmoved(x, y)
	sceneManager:wheelmoved(x, y)
end

---@param x number
---@param y number
---@param button integer
function love.mousepressed(x, y, button)
	sceneManager:mousepressed(x, y, button)
end

---@param x number
---@param y number
---@param button integer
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
