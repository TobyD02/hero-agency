local class = require("core.class")

---@alias Gesture "press"|"click"|"drag" What a mouse button has to do
---@alias Modifier "shift"|"ctrl"|"alt"

---@alias Wheel "up"|"down"

--- One input that gives a command. It has one of a key, a mouse button or a wheel direction.
---@class Binding
---@field command string
---@field key string? A LÖVE key name
---@field button integer? A LÖVE mouse button number
---@field wheel Wheel?
---@field gesture Gesture? For a button. A click if left out.
---@field modifier Modifier? Must be held. Without one, the binding works whatever is held.

---@class Command
---@field name string
---@field x number Where the pointer is, in the coordinates given to Input
---@field y number
---@field fromX number Where a drag began; the same as x and y for anything else
---@field fromY number

--- A part of the help line for a command
---@class HelpEntry
---@field command string
---@field last string? Ends a run of commands from `command`, written as the first input to the last
---@field text string What the command does
---@field suffix string? Follows the input's name, to say what it is used on

--- Where a mouse button that is still down was pressed
---@class HeldButton
---@field [1] number
---@field [2] number
---@field takenX number? Where the pointer was when `takeDrag` last gave its movement
---@field takenY number?

--- Turns keys, mouse buttons and the wheel into named commands, as its bindings say
---@class Input
---@field _bindings Binding[]
---@field _isDown fun(...: string): boolean Whether any of the keys is held
---@field _held table<integer, HeldButton>
---@field _x number Last known pointer position
---@field _y number
local Input = class()

--- Pixels the mouse must travel for a press to be a drag rather than a click
local DRAG_DISTANCE = 6
--- Between the entries on one line of help
local HELP_GAP = "   "

---@type table<Modifier, string[]>
local MODIFIER_KEYS = { shift = { "lshift", "rshift" }, ctrl = { "lctrl", "rctrl" }, alt = { "lalt", "ralt" } }
--- Names that are not just the key or button capitalised
---@type table<string, string>
local KEY_NAMES = { escape = "Esc" }
---@type table<integer, string>
local BUTTON_NAMES = { [1] = "", [2] = "right ", [3] = "middle " }

---@param text string
---@return string
local function capitalise(text)
	return (text:gsub("^%l", string.upper))
end

--- How a binding's input is written in the help
---@param binding Binding
---@return string
local function inputName(binding)
	local name
	if binding.key then
		name = KEY_NAMES[binding.key] or capitalise(binding.key)
	elseif binding.wheel then
		name = "scroll " .. binding.wheel
	else
		local button = BUTTON_NAMES[binding.button] or ("button " .. binding.button .. " ")
		name = button .. (binding.gesture == "drag" and "drag" or "click")
	end

	if binding.modifier then
		return capitalise(binding.modifier) .. " " .. name:lower()
	end

	return capitalise(name)
end

---@param bindings Binding[] Where two fit, one with a modifier wins, and otherwise the first
---@param isDown fun(...: string): boolean Such as love.keyboard.isDown
---@return Input
function Input.new(bindings, isDown)
	local self = setmetatable({ _bindings = bindings, _isDown = isDown, _held = {}, _x = 0, _y = 0 }, Input)
	return self --[[@as Input]]
end

---@param self Input
---@param fits fun(binding: Binding): boolean
---@return Binding?
function Input:_find(fits)
	local found

	for _, binding in ipairs(self._bindings) do
		if fits(binding) then
			if not binding.modifier then
				found = found or binding
			elseif self._isDown(unpack(MODIFIER_KEYS[binding.modifier])) then
				return binding
			end
		end
	end

	return found
end

---@param self Input
---@param button integer
---@param gesture Gesture
---@return Binding?
function Input:_findButton(button, gesture)
	return self:_find(function(binding)
		return binding.button == button and (binding.gesture or "click") == gesture
	end)
end

---@param self Input
---@param binding Binding?
---@param fromX number?
---@param fromY number?
---@return Command?
function Input:_command(binding, fromX, fromY)
	if not binding then
		return
	end

	return { name = binding.command, x = self._x, y = self._y, fromX = fromX or self._x, fromY = fromY or self._y }
end

--- Whether the pointer is far enough from a point for a press there to be a drag
---@param self Input
---@param x number
---@param y number
---@return boolean
function Input:_isDragFrom(x, y)
	return math.abs(self._x - x) > DRAG_DISTANCE or math.abs(self._y - y) > DRAG_DISTANCE
end

---@param self Input
---@param key string
---@return Command?
function Input:keypressed(key)
	return self:_command(self:_find(function(binding)
		return binding.key == key
	end))
end

--- The command for a turn of the wheel. Only up and down count.
---@param self Input
---@param y number Positive for up, as LÖVE gives it
---@return Command?
function Input:wheelmoved(y)
	if y == 0 then
		return
	end

	local direction = y > 0 and "up" or "down"
	return self:_command(self:_find(function(binding)
		return binding.wheel == direction
	end))
end

---@param self Input
---@param x number
---@param y number
---@param button integer
---@return Command?
function Input:mousepressed(x, y, button)
	self._x, self._y = x, y
	self._held[button] = { x, y }

	return self:_command(self:_findButton(button, "press"))
end

--- A click, or a drag if the pointer is now far from where the button went down
---@param self Input
---@param x number
---@param y number
---@param button integer
---@return Command?
function Input:mousereleased(x, y, button)
	self._x, self._y = x, y

	local from = self._held[button]
	if not from then
		return
	end
	self._held[button] = nil

	if self:_isDragFrom(from[1], from[2]) then
		return self:_command(self:_findButton(button, "drag"), from[1], from[2])
	end

	return self:_command(self:_findButton(button, "click"))
end

---@param self Input
---@param x number
---@param y number
function Input:mousemoved(x, y)
	self._x, self._y = x, y
end

--- Whether a key bound to the command is down now, for what goes on as long as it is
---@param self Input
---@param command string
---@return boolean
function Input:isHeld(command)
	for _, binding in ipairs(self._bindings) do
		if binding.command == command and binding.key and self._isDown(binding.key) then
			return true
		end
	end

	return false
end

--- Forgets the held buttons, so that releasing them gives no command
---@param self Input
function Input:reset()
	self._held = {}
end

--- The drag under way that will give a command when let go
---@param self Input
---@param command string
---@return number? fromX Nil if there is no such drag, as are the rest
---@return number? fromY
---@return number? x
---@return number? y
function Input:getDrag(command)
	for button, from in pairs(self._held) do
		local binding = self:_isDragFrom(from[1], from[2]) and self:_findButton(button, "drag")
		if binding and binding.command == command then
			return from[1], from[2], self._x, self._y
		end
	end
end

--- How far a drag under way has moved since this was last asked, for what follows the pointer. The
--- first answer is measured from where the button went down.
---@param self Input
---@param command string
---@return number? dx Nil if there is no such drag, as is dy
---@return number? dy
function Input:takeDrag(command)
	local dx, dy

	for button, from in pairs(self._held) do
		local binding = self:_findButton(button, "drag")
		if binding and binding.command == command and (from.takenX or self:_isDragFrom(from[1], from[2])) then
			dx, dy = self._x - (from.takenX or from[1]), self._y - (from.takenY or from[2])
			from.takenX, from.takenY = self._x, self._y
		end
	end

	return dx, dy
end

--- How the inputs bound to a command are written, as in the help
---@param self Input
---@param command string
---@return string? names Nil if nothing is bound to it
function Input:nameOf(command)
	local names = {}
	for _, binding in ipairs(self._bindings) do
		if binding.command == command then
			table.insert(names, inputName(binding))
		end
	end

	if #names > 0 then
		return table.concat(names, " or ")
	end
end

--- One line of help for each row, naming the inputs bound to its commands. Commands with no binding
--- are left out, and so is a row left with nothing.
---@param rows HelpEntry[][]
---@return string
function Input:describe(rows)
	local lines = {}

	for _, row in ipairs(rows) do
		local parts = {}
		for _, entry in ipairs(row) do
			local names = self:nameOf(entry.command)
			if names then
				if entry.last then
					names = names .. " to " .. self:nameOf(entry.last)
				end
				local input = names .. (entry.suffix and " " .. entry.suffix or "")
				table.insert(parts, input .. ": " .. entry.text)
			end
		end

		if #parts > 0 then
			table.insert(lines, table.concat(parts, HELP_GAP))
		end
	end

	return table.concat(lines, "\n")
end

return Input
