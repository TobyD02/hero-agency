local class = require("core.class")
local look = require("game.config.look")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")

--- A row of buttons at the bottom of the window, one for each action, in UI coordinates
---@class ActionBar
---@field _buttons Button[] In the order of ACTIONS
---@field _bounds Rect Round all of the buttons
local ActionBar = class()

--- The command of each action has the action's name
---@type { action: UnitAction, label: string }[]
local ACTIONS = {
	{ action = "attack", label = "Attack" },
	{ action = "block", label = "Guard" },
	{ action = "heal", label = "Heal" },
}
local WIDTH = 110
local HEIGHT = 40
local BOTTOM_GAP = 16

---@param windowWidth number
---@param windowHeight number
---@return ActionBar
function ActionBar.new(windowWidth, windowHeight)
	local width = WIDTH * #ACTIONS
	local left = (windowWidth - width) / 2
	local top = windowHeight - HEIGHT - BOTTOM_GAP

	local buttons = {}
	for index, entry in ipairs(ACTIONS) do
		local bounds = Rect.new(left + (index - 1) * WIDTH, top, WIDTH, HEIGHT)
		buttons[index] = Button.new(bounds, entry.label, look.buttonColours)
	end

	local self = setmetatable({ _buttons = buttons, _bounds = Rect.new(left, top, width, HEIGHT) }, ActionBar)
	return self --[[@as ActionBar]]
end

--- Whether the point is on the bar, so that a click there is not one on the world
---@param self ActionBar
---@param x number
---@param y number
---@return boolean
function ActionBar:covers(x, y)
	return self._bounds:contains(x, y)
end

---@param self ActionBar
---@param x number
---@param y number
---@return UnitAction? action The one whose button covers the point
function ActionBar:actionAt(x, y)
	for index, button in ipairs(self._buttons) do
		if button:contains(x, y) then
			return ACTIONS[index].action
		end
	end
end

--- What is written on an action's button
---@param label string
---@param key string? The name of the input that chooses it
---@param count integer How many selected heroes are doing it
---@return string
function ActionBar.describe(label, key, count)
	local text = key and key .. ": " .. label or label
	return count > 0 and text .. " (" .. count .. ")" or text
end

--- Highlights the actions that selected heroes are doing. Those none of them can do are greyed out.
---@param self ActionBar
---@param counts table<UnitAction, integer> Selected heroes doing each action
---@param available table<UnitAction, boolean> Those some selected hero can do
---@param keys table<UnitAction, string> The name of the input for each action
---@param mouseX number
---@param mouseY number
function ActionBar:draw(counts, available, keys, mouseX, mouseY)
	for index, button in ipairs(self._buttons) do
		local entry = ACTIONS[index]
		local count = counts[entry.action] or 0
		local disabled = not available[entry.action]
		button:setLabel(ActionBar.describe(entry.label, keys[entry.action], count))
		button:draw(count > 0 or (not disabled and button:contains(mouseX, mouseY)), disabled)
	end
end

return ActionBar
