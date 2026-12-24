--- LuaLS reports the LOVE callbacks as redefining the library stubs.
---@diagnostic disable: duplicate-set-field

local Constants = require("constants")
local bindings = require("game.config.bindings")
local sounds = require("game.config.sounds")
local debugConfig = require("game.config.debug")
local Log = require("core.log")
local Random = require("core.random")
local Audio = require("core.audio.audio")
local Input = require("core.input.input")
local SceneManager = require("core.scene_manager")
local MissionPlan = require("game.mission_map.mission_plan")
local MissionFlow = require("game.mission_flow")
local Squad = require("game.squad")
local Save = require("core.save")
local Campaign = require("game.campaign.campaign")
local campaignConfig = require("game.config.campaign")
local Profile = require("game.people.profile")
local Scorer = require("game.scorer")
local AgencyScene = require("game.scenes.agency_scene")
local GameOverScene = require("game.scenes.game_over_scene")
local TeamScene = require("game.scenes.team_scene")
local HeroScene = require("game.scenes.hero_scene")
local HeadquartersScene = require("game.scenes.headquarters_scene")
local PickTeamScene = require("game.scenes.pick_team_scene")

---@type SceneManager
local sceneManager
---@type Audio
local audio
---@type Campaign
local campaign

---@type SaveFiles
local saveFiles = {
	read = function(path)
		return (love.filesystem.read(path)) -- The text only, not its size
	end,
	write = love.filesystem.write,
}

local function toggleFullscreen()
	love.window.setFullscreen(not love.window.getFullscreen(), "desktop")
	love.resize(love.graphics.getDimensions())
	Log.info("Fullscreen", { on = love.window.getFullscreen() })
end

local function toggleMute()
	audio:toggleMute()
end

local input = Input.new(bindings, love.keyboard.isDown)
sceneManager = SceneManager.new(input, { fullscreen = toggleFullscreen, mute = toggleMute })

--- What the LÖVE callbacks go to: the scenes, or in debug mode the overlay in front of them. The
--- overlay also uses the arguments that the scenes ignore.
---@class App
---@field draw fun(self: App)
---@field update fun(self: App, dt: number)
---@field keypressed fun(self: App, key: string, scancode: string, isRepeat: boolean)
---@field resize fun(self: App, width: number, height: number)
---@field wheelmoved fun(self: App, x: number, y: number)
---@field mousepressed fun(self: App, x: number, y: number, button: integer, isTouch: boolean, presses: integer)
---@field mousereleased fun(self: App, x: number, y: number, button: integer, isTouch: boolean, presses: integer)
---@field mousemoved fun(self: App, x: number, y: number, dx: number, dy: number, isTouch: boolean)

---@type App
local app = sceneManager --[[@as App]]

local function saveCampaign()
	Save.write(saveFiles, campaignConfig.savePath, campaign:toData())
end

--- The campaign saved, or a new one if there is none or it can't be played
---@return Campaign
local function loadCampaign()
	local data = Save.read(saveFiles, campaignConfig.savePath)
	if data then
		local restored, problem = Campaign.restore(data)
		if restored then
			return restored
		end
		Log.warning("Starting a new campaign", { problem = problem })
	end

	return Campaign.new(love.math.random(1, Random.largestSeed) --[[@as integer]])
end

local showAgency

local function newCampaign()
	campaign = Campaign.new(love.math.random(1, Random.largestSeed) --[[@as integer]])
end

--- Plays the mission of a call with those chosen. The agency's clock stands still meanwhile.
---@param call Call
---@param heroes Person[] No more than a squad, and at least one
local function startMission(call, heroes)
	campaign:setLastSquad(heroes)
	saveCampaign() -- The call stays until its mission ends, so quitting or a crash leaves it to be played again

	local agencySize = campaign:getHeadquarters():getBuilding()
	local plan = MissionPlan.new(call, Random.new(call.seed):asFunction(), agencySize)
	local profiles, healthShares = {}, {}
	for _, person in ipairs(heroes) do
		table.insert(profiles, Profile.derive(person))
		table.insert(healthShares, campaign:getHealthShare(person))
		Log.info("Hero", { name = person.firstName .. " " .. person.lastName, stats = person.stats })
	end
	Log.info("Mission started", { seed = call.seed, difficulty = call.difficulty, squadSize = #profiles })

	local squad = Squad.new(profiles, healthShares)

	local scorer = Scorer.new()

	---@param completed boolean
	---@return MissionGain[]
	local function endMission(completed)
		local gains = campaign:finishMission(call, completed, squad:getStates(), scorer:getExperience(completed))
		saveCampaign()
		return gains
	end

	MissionFlow.new(sceneManager, plan, call.seed, squad, scorer, audio, endMission, showAgency):begin()
end

local function showGameOver()
	Log.info("Game over")
	sceneManager:load(GameOverScene.new(audio, function()
		newCampaign()
		saveCampaign()
		showAgency()
	end))
end

--- Choosing who answers a call, which stays open if the player backs out
---@param callId integer
local function answerCall(callId)
	local call = campaign:getAgency():getCall(callId)
	if not call then
		return
	end
	Log.info("Showing the team picker", { callId = callId })
	sceneManager:load(PickTeamScene.new(campaign, call, audio, function(heroes)
		startMission(call, heroes)
	end, showAgency))
end

local function showTeam()
	Log.info("Showing the team")

	---@param person Person
	local function showHero(person)
		Log.info("Showing a hero", { id = person.id })
		sceneManager:load(HeroScene.new(person, audio, function()
			saveCampaign()
			showTeam()
		end))
	end

	sceneManager:load(TeamScene.new(campaign, audio, function()
		saveCampaign()
		showAgency()
	end, showHero))
end

local function showHeadquarters()
	Log.info("Showing the headquarters")
	sceneManager:load(HeadquartersScene.new(campaign, audio, function()
		saveCampaign()
		showAgency()
	end))
end

--- The screens reached from the management panel
---@type table<ManagementScreen, fun()>
local managementScreens = { team = showTeam, headquarters = showHeadquarters }

--- The agency is where the game starts and where a mission returns to, unless the campaign is over
function showAgency()
	if campaign:getStandings():isHopeLost() then
		showGameOver()
		return
	end
	Log.info("Showing the agency")
	sceneManager:load(AgencyScene.new(campaign, audio, answerCall, showAgency, function(screen)
		managementScreens[screen]()
	end))
end

---@return number kilobytes
local function luaMemory()
	return collectgarbage("count")
end

---@return number bytes
local function textureMemory()
	return love.graphics.getStats().texturememory
end

--- Puts the debug overlay in front of the scenes. Nothing of it is loaded otherwise.
local function addDebugOverlay()
	-- `any` because Slab's own type definitions don't match its code
	local Slab = require("lib.Slab") --[[@as any]]
	Slab.SetINIStatePath(nil) -- Don't save window positions to a file
	Slab.Initialize({}, true) -- We forward the events, rather than Slab hooking them

	local style = Slab.GetStyle()
	local barHeight = style.Font:getHeight() + style.MenuPadH
	--- The game's window is the part below the menu bar, so what it draws stays inside it
	---@param offset number
	---@param drawGame fun()
	local function place(offset, drawGame)
		love.graphics.push()
		love.graphics.translate(0, offset)
		love.graphics.setScissor(0, offset, love.graphics.getWidth(), love.graphics.getHeight() - offset)
		drawGame()
		love.graphics.setScissor()
		love.graphics.pop()
	end
	local overlay = require("core.debug.overlay").new(Slab, sceneManager, debugConfig.toggleKey, barHeight, place)
	app = overlay --[[@as App]]
	app:resize(love.graphics.getDimensions()) -- The game now has less of the window

	local scroll = require("core.debug.slab_scroll")
	local console = require("core.debug.console").new(scroll --[[@as ListScroll]])
	overlay:addWindow("Console", function(gui)
		console:draw(gui)
	end)

	local performance = require("core.debug.performance").new({
		fps = love.timer.getFPS,
		luaMemory = luaMemory,
		textureMemory = textureMemory,
	})
	overlay:addWindow("Performance", function(gui)
		performance:draw(gui)
	end)

	local campaignWindow = require("game.debug.campaign_window").new(function()
		return campaign
	end, saveCampaign)
	overlay:addWindow("Campaign", function(gui)
		campaignWindow:draw(gui)
	end)

	-- Events only the GUI uses
	---@param key string
	---@param scancode string
	function love.keyreleased(key, scancode)
		overlay:keyreleased(key, scancode)
	end

	---@param text string
	function love.textinput(text)
		overlay:textinput(text)
	end
end

function love.load()
	io.stdout:setvbuf("line") -- Logs appear as they happen, even when piped
	Log.configure({ level = debugConfig.logLevel, output = print })

	love.window.setMode(Constants.GAME_WIDTH, Constants.GAME_HEIGHT, {
		resizable = true,
		minwidth = Constants.MIN_WINDOW_WIDTH,
		minheight = Constants.MIN_WINDOW_HEIGHT,
	})
	sceneManager:resize(love.graphics.getDimensions()) -- The window may not be the size asked for
	love.graphics.setDefaultFilter("nearest", "nearest", 0) -- Set filter to nearest neighbors

	if debugConfig.debugMode then
		addDebugOverlay()
	end

	audio = Audio.new(love.audio --[[@as AudioBackend]], sounds)
	audio:playMusic("theme")

	campaign = loadCampaign()
	showAgency()
end

function love.quit()
	saveCampaign()
end

function love.draw()
	love.graphics.push("all") -- Slab leaves its font set, which would change the game's text
	app:draw()
	love.graphics.pop()
end

---@param dt number
function love.update(dt)
	app:update(dt)
end

---@param width number
---@param height number
function love.resize(width, height)
	app:resize(width, height)
end

---@param key string
---@param scancode string
---@param isRepeat boolean
function love.keypressed(key, scancode, isRepeat)
	app:keypressed(key, scancode, isRepeat)
end

---@param x number
---@param y number
function love.wheelmoved(x, y)
	app:wheelmoved(x, y)
end

---@param x number
---@param y number
---@param button integer
---@param isTouch boolean
---@param presses integer
function love.mousepressed(x, y, button, isTouch, presses)
	app:mousepressed(x, y, button, isTouch, presses)
end

---@param x number
---@param y number
---@param button integer
---@param isTouch boolean
---@param presses integer
function love.mousereleased(x, y, button, isTouch, presses)
	app:mousereleased(x, y, button, isTouch, presses)
end

---@param x number
---@param y number
---@param dx number
---@param dy number
---@param isTouch boolean
function love.mousemoved(x, y, dx, dy, isTouch)
	app:mousemoved(x, y, dx, dy, isTouch)
end
