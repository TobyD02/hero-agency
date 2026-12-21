local Overlay = require("core.debug.overlay")

--- A GUI that records nothing: tests set `hovered`, `focused` and which widgets answer
---@return table<string, any> gui
local function newGui()
	---@type table<string, any>
	local gui = { hovered = false, focused = false, menuOpen = false, clicked = nil, closing = false }
	for _, name in ipairs({ "Update", "Draw", "EndMainMenuBar", "EndMenu", "EndWindow", "MenuItem" }) do
		gui[name] = function() end
	end
	for _, name in ipairs({ "KeyPressed", "KeyReleased", "TextInput", "WheelMoved" }) do
		gui["On" .. name] = function() end
	end
	for _, name in ipairs({ "MousePressed", "MouseReleased", "MouseMoved" }) do
		gui["On" .. name] = function() end
	end
	gui.IsVoidHovered = function()
		return not gui.hovered
	end
	gui.IsAnyInputFocused = function()
		return gui.focused
	end
	gui.BeginMainMenuBar = function()
		return true
	end
	gui.BeginMenu = function()
		return gui.menuOpen
	end
	gui.MenuItemChecked = function(title)
		return title == gui.clicked
	end
	gui.BeginWindow = function(_, options)
		options.IsOpen = not gui.closing
		return options.IsOpen
	end
	return gui
end

---@return Overlay overlay
---@return table gui
---@return table target
local function newOverlay()
	local gui, target = newGui(), {}
	for _, name in ipairs({
		"update",
		"draw",
		"keypressed",
		"wheelmoved",
		"mousepressed",
		"mousereleased",
		"mousemoved",
		"resize",
	}) do
		target[name] = function() end
		spy.on(target, name)
	end
	return Overlay.new(gui --[[@as OverlayGui]], target --[[@as SceneManager]], "`"), gui, target
end

describe("Overlay input", function()
	it("passes input the GUI doesn't use to the game", function()
		local overlay, _, target = newOverlay()

		overlay:keypressed("space", "space", false)
		overlay:wheelmoved(0, 1)
		overlay:mousemoved(1, 2, 3, 4, false)
		overlay:mousepressed(1, 2, 1, false, 1)
		overlay:mousereleased(1, 2, 1, false, 1)

		assert.spy(target.keypressed).was.called_with(target, "space")
		assert.spy(target.wheelmoved).was.called_with(target, 0, 1)
		assert.spy(target.mousemoved).was.called_with(target, 1, 2, 3, 4)
		assert.spy(target.mousepressed).was.called_with(target, 1, 2, 1)
		assert.spy(target.mousereleased).was.called_with(target, 1, 2, 1)
	end)

	it("tells the game of a new window size", function()
		local overlay, _, target = newOverlay()

		overlay:resize(800, 600)

		assert.spy(target.resize).was.called_with(target, 800, 600)
	end)

	it("keeps the mouse from the game over the GUI", function()
		local overlay, gui, target = newOverlay()
		gui.hovered = true

		overlay:wheelmoved(0, 1)
		overlay:mousemoved(1, 2, 3, 4, false)
		overlay:mousepressed(1, 2, 1, false, 1)
		gui.hovered = false
		overlay:mousemoved(5, 6, 4, 4, false)
		overlay:mousereleased(5, 6, 1, false, 1)

		assert.spy(target.wheelmoved).was.called(0)
		assert.spy(target.mousemoved).was.called(0)
		assert.spy(target.mousepressed).was.called(0)
		assert.spy(target.mousereleased).was.called(0)
	end)

	it("finishes the game's drag over the GUI", function()
		local overlay, gui, target = newOverlay()

		overlay:mousepressed(1, 2, 1, false, 1)
		gui.hovered = true
		overlay:mousemoved(5, 6, 4, 4, false)
		overlay:mousereleased(5, 6, 1, false, 1)

		assert.spy(target.mousemoved).was.called(1)
		assert.spy(target.mousereleased).was.called(1)
	end)

	it("keeps a click that closes the menu from the game", function()
		local overlay, gui, target = newOverlay()
		gui.menuOpen = true
		overlay:update(0.1)

		overlay:mousepressed(1, 2, 1, false, 1)

		assert.spy(target.mousepressed).was.called(0)
	end)

	it("keeps keys from the game while a GUI field has focus", function()
		local overlay, gui, target = newOverlay()
		gui.focused = true

		overlay:keypressed("s", "s", false)

		assert.spy(target.keypressed).was.called(0)
	end)

	it("takes nothing but the toggle key while hidden", function()
		local overlay, gui, target = newOverlay()
		gui.hovered, gui.focused = true, true
		local drawn = spy.on(gui, "Draw")

		overlay:keypressed("`", "`", false)
		overlay:keypressed("s", "s", false)
		overlay:mousepressed(1, 2, 1, false, 1)
		overlay:draw()

		assert.spy(target.keypressed).was.called(1)
		assert.spy(target.mousepressed).was.called(1)
		assert.spy(drawn).was.called(0)

		overlay:keypressed("`", "`", false)
		overlay:draw()

		assert.spy(drawn).was.called(1)
	end)
end)

describe("Overlay windows", function()
	it("opens a window from the menu and closes it from its close button", function()
		local overlay, gui = newOverlay()
		local draw = spy.new(function() end)
		overlay:addWindow("Test", draw --[[@as fun(gui: OverlayGui)]])

		overlay:update(0.1)
		assert.spy(draw).was.called(0)

		gui.menuOpen, gui.clicked = true, "Test"
		overlay:update(0.1)
		assert.spy(draw).was.called(1)

		gui.clicked, gui.closing = nil, true
		overlay:update(0.1)
		gui.closing = false
		overlay:update(0.1)
		assert.spy(draw).was.called(1)
	end)

	it("gives windows a position, which Slab needs to undock them", function()
		local overlay, gui = newOverlay()
		local options
		gui.BeginWindow = function(_, given)
			options = given
			return true
		end
		overlay:addWindow("Test", function() end)
		gui.menuOpen, gui.clicked = true, "Test"

		overlay:update(0.1)

		assert.is_number(options.X)
		assert.is_number(options.Y)
	end)
end)

describe("Overlay layout", function()
	---@return Overlay overlay
	---@return table target
	local function newBarOverlay()
		local overlay, gui, target = newOverlay()
		overlay = Overlay.new(gui --[[@as OverlayGui]], target --[[@as SceneManager]], "`", 20)
		return overlay, target
	end

	it("gives the game the window below the menu bar", function()
		local overlay, target = newBarOverlay()
		overlay:resize(800, 600)
		assert.spy(target.resize).was.called_with(target, 800, 580)

		overlay:keypressed("`", "`", false)
		assert.spy(target.resize).was.called_with(target, 800, 600)
	end)

	it("tells the game where the pointer is within its own window", function()
		local overlay, target = newBarOverlay()
		overlay:resize(800, 600)
		overlay:mousepressed(100, 70, 1, false, 1)
		assert.spy(target.mousepressed).was.called_with(target, 100, 50, 1)
	end)
end)
