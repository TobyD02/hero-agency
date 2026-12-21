local class = require("core.class")
local look = require("game.config.look")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")

--- A column of buttons beside a hero, one for each action, in UI coordinates
---@class ActionMenu
---@field _buttons Button[] In the order of ACTIONS
---@field _current UnitAction Highlighted
local ActionMenu = class()

---@type { action: UnitAction, label: string }[]
local ACTIONS = {
	{ action = "attack", label = "Attack" },
	{ action = "block", label = "Block" },
	{ action = "heal", label = "Heal" },
}
local WIDTH = 90
local HEIGHT = 28
--- Sideways distance from the hero to the menu, leaving the hero in view
local GAP = 24

--- Opens to the right of the point, or to the left where that would leave the window
---@param x number The hero's position
---@param y number
---@param current UnitAction
---@param windowWidth number
---@param windowHeight number
---@return ActionMenu
function ActionMenu.new(x, y, current, windowWidth, windowHeight)
	local left = x + GAP
	if left + WIDTH > windowWidth then
		left = x - GAP - WIDTH
	end
	local height = HEIGHT * #ACTIONS
	local top = math.max(0, math.min(y - height / 2, windowHeight - height))

	local buttons = {}
	for index, entry in ipairs(ACTIONS) do
		buttons[index] = Button.new(Rect.new(left, top + (index - 1) * HEIGHT, WIDTH, HEIGHT), entry.label, look.buttonColours)
	end

	local self = setmetatable({ _buttons = buttons, _current = current }, ActionMenu)
	return self --[[@as ActionMenu]]
end

---@param self ActionMenu
---@param x number
---@param y number
---@return UnitAction? action The one whose button covers the point
function ActionMenu:actionAt(x, y)
	for index, button in ipairs(self._buttons) do
		if button:contains(x, y) then
			return ACTIONS[index].action
		end
	end
end

---@param self ActionMenu
---@param mouseX number
---@param mouseY number
function ActionMenu:draw(mouseX, mouseY)
	for index, button in ipairs(self._buttons) do
		button:draw(ACTIONS[index].action == self._current or button:contains(mouseX, mouseY))
	end
end

return ActionMenu
