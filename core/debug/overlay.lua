local class = require("core.class")
local Log = require("core.log")

--- Where a window opens, before it is dragged
local WINDOW_X, WINDOW_Y = 50, 50

--- What the overlay uses of the GUI library (Slab), which must be initialised to have its events
--- forwarded rather than to hook them itself
---@class OverlayGui
---@field Update fun(dt: number)
---@field Draw fun()
---@field IsVoidHovered fun(): boolean
---@field IsAnyInputFocused fun(): boolean
---@field BeginMainMenuBar fun(): boolean
---@field EndMainMenuBar fun()
---@field BeginMenu fun(label: string): boolean
---@field EndMenu fun()
---@field MenuItem fun(label: string, options: table): boolean
---@field MenuItemChecked fun(label: string, checked: boolean): boolean
---@field BeginComboBox fun(id: string, options: table): boolean
---@field EndComboBox fun()
---@field TextSelectable fun(label: string): boolean
---@field Text fun(label: string, options: table?)
---@field CheckBox fun(checked: boolean, label: string): boolean
---@field Button fun(label: string): boolean
---@field SameLine fun()
---@field BeginListBox fun(id: string, options: table)
---@field EndListBox fun()
---@field BeginWindow fun(id: string, options: table): boolean
---@field EndWindow fun()
---@field OnKeyPressed fun(key: string, scancode: string, isRepeat: boolean)
---@field OnKeyReleased fun(key: string, scancode: string)
---@field OnTextInput fun(text: string)
---@field OnMousePressed fun(x: number, y: number, button: integer, isTouch: boolean, presses: integer)
---@field OnMouseReleased fun(x: number, y: number, button: integer, isTouch: boolean, presses: integer)
---@field OnMouseMoved fun(x: number, y: number, dx: number, dy: number, isTouch: boolean)
---@field OnWheelMoved fun(x: number, y: number)

---@class DebugWindow
---@field title string
---@field draw fun(gui: OverlayGui) Adds the window's contents
---@field open boolean

--- The debug GUI. Its menu bar takes a strip along the top of the window, and the game fills the rest
--- as a window of its own, so nothing of the game is hidden. It takes the game's events first and
--- passes on those the GUI does not use.
---@class Overlay
---@field _gui OverlayGui
---@field _target SceneManager
---@field _toggleKey string
---@field _place fun(offset: number, drawGame: fun()) Draws the game that far down the window
---@field _barHeight number The height of the menu bar, which the game is moved down by
---@field _width number? The window's size, once known
---@field _height number?
---@field _visible boolean
---@field _windows DebugWindow[]
---@field _menuOpen boolean
---@field _guiButtons table<integer, true> Held mouse buttons that went down on the GUI
---@field _targetButtons table<integer, true> Held mouse buttons that went down on the game
local Overlay = class()

---@param gui OverlayGui
---@param target SceneManager
---@param toggleKey string A LÖVE key name, which shows and hides the overlay
---@param barHeight number? Of the menu bar. Nothing is made room for if it is nil.
---@param place (fun(offset: number, drawGame: fun()))? Draws the game moved down and cut off at the window's edge. Draws it where it is if nil.
---@return Overlay
function Overlay.new(gui, target, toggleKey, barHeight, place)
	local self = setmetatable({
		_gui = gui,
		_target = target,
		_toggleKey = toggleKey,
		_barHeight = barHeight or 0,
		_place = place or function(_, drawGame)
			drawGame()
		end,
		_visible = true,
		_windows = {},
		_menuOpen = false,
		_guiButtons = {},
		_targetButtons = {},
	}, Overlay)
	return self --[[@as Overlay]]
end

--- Lists a window in the menu bar. It starts closed.
---@param title string Must differ from the other windows' titles
---@param draw fun(gui: OverlayGui)
function Overlay:addWindow(title, draw)
	table.insert(self._windows, { title = title, draw = draw, open = false })
end

---@param self Overlay
function Overlay:_menuBar()
	local gui = self._gui
	self._menuOpen = false

	if not gui.BeginMainMenuBar() then
		return
	end

	if gui.BeginMenu("Windows") then
		self._menuOpen = true

		for _, window in ipairs(self._windows) do
			if gui.MenuItemChecked(window.title, window.open) then
				window.open = not window.open
			end
		end
		if #self._windows == 0 then
			gui.MenuItem("No windows yet", { Enabled = false })
		end

		gui.EndMenu()
	end

	gui.EndMainMenuBar()
end

---@param dt number
function Overlay:update(dt)
	self._target:update(dt)
	if not self._visible then
		return
	end

	local gui = self._gui
	gui.Update(dt)
	self:_menuBar()

	for _, window in ipairs(self._windows) do
		if window.open then
			-- The GUI sets IsOpen to false when the window's close button is clicked
			-- X and Y are needed to undock: Slab saves them on docking, and crashes if they are nil
			local options = { Title = window.title, X = WINDOW_X, Y = WINDOW_Y, IsOpen = true }
			if gui.BeginWindow(window.title, options) then
				window.draw(gui)
			end
			gui.EndWindow()
			window.open = options.IsOpen
		end
	end
end

--- How far down the game starts
---@param self Overlay
---@return number
function Overlay:_offset()
	return self._visible and self._barHeight or 0
end

--- Gives the game the window below the menu bar
---@param self Overlay
function Overlay:_resizeTarget()
	local width, height = self._width, self._height
	if width and height then
		self._target:resize(width, height - self:_offset())
	end
end

function Overlay:draw()
	local target = self._target
	local offset = self:_offset()
	self._place(offset, function()
		target:draw()
	end)
	if self._visible then
		self._gui.Draw()
	end
end

--- Whether the pointer is the GUI's: over part of it, or anywhere while its menu is open, as a click
--- then closes the menu
---@param self Overlay
---@return boolean
function Overlay:_wantsPointer()
	return self._visible and (self._menuOpen or not self._gui.IsVoidHovered())
end

--- The GUI reads the window's size itself, and is not scaled
---@param width number
---@param height number
function Overlay:resize(width, height)
	self._width, self._height = width, height
	self:_resizeTarget()
end

---@param key string
---@param scancode string
---@param isRepeat boolean
function Overlay:keypressed(key, scancode, isRepeat)
	if key == self._toggleKey then
		self._visible = not self._visible
		self:_resizeTarget()
		Log.debug("Debug overlay", { visible = self._visible })
		return
	end

	if self._visible then
		self._gui.OnKeyPressed(key, scancode, isRepeat)
		if self._gui.IsAnyInputFocused() then
			return
		end
	end

	self._target:keypressed(key)
end

---@param key string
---@param scancode string
function Overlay:keyreleased(key, scancode)
	if self._visible then
		self._gui.OnKeyReleased(key, scancode)
	end
end

---@param text string
function Overlay:textinput(text)
	if self._visible then
		self._gui.OnTextInput(text)
	end
end

---@param x number
---@param y number
function Overlay:wheelmoved(x, y)
	if self:_wantsPointer() then
		self._gui.OnWheelMoved(x, y)
	else
		self._target:wheelmoved(x, y)
	end
end

---@param x number
---@param y number
---@param button integer
---@param isTouch boolean
---@param presses integer
function Overlay:mousepressed(x, y, button, isTouch, presses)
	local wanted = self:_wantsPointer()
	if self._visible then
		self._gui.OnMousePressed(x, y, button, isTouch, presses)
	end

	if wanted then
		self._guiButtons[button] = true
	else
		self._targetButtons[button] = true
		self._target:mousepressed(x, y - self:_offset(), button)
	end
end

--- Goes to whichever had the press, wherever the pointer is now
---@param x number
---@param y number
---@param button integer
---@param isTouch boolean
---@param presses integer
function Overlay:mousereleased(x, y, button, isTouch, presses)
	if self._visible then
		self._gui.OnMouseReleased(x, y, button, isTouch, presses)
	end

	if self._targetButtons[button] then
		self._target:mousereleased(x, y - self:_offset(), button)
	end
	self._guiButtons[button], self._targetButtons[button] = nil, nil
end

--- A drag stays with whichever it began on
---@param x number
---@param y number
---@param dx number
---@param dy number
---@param isTouch boolean
function Overlay:mousemoved(x, y, dx, dy, isTouch)
	if self._visible then
		self._gui.OnMouseMoved(x, y, dx, dy, isTouch)
	end

	if next(self._targetButtons) or not (next(self._guiButtons) or self:_wantsPointer()) then
		self._target:mousemoved(x, y - self:_offset(), dx, dy)
	end
end

return Overlay
