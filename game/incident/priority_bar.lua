local class = require("core.class")
local look = require("game.config.look")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")

--- A row of buttons at the bottom of the window, one for each priority, in UI coordinates
---@class PriorityBar
---@field _buttons Button[] In the order of PRIORITIES
---@field _bounds Rect Round all of the buttons
local PriorityBar = class()

--- The command of each priority has the priority's name
---@type { priority: UnitPriority, label: string }[]
local PRIORITIES = {
	{ priority = "fight", label = "Fight" },
	{ priority = "support", label = "Support" },
	{ priority = "objective", label = "Objective" },
}
local WIDTH = 110
local HEIGHT = 40
local BOTTOM_GAP = 16

---@param windowWidth number
---@param windowHeight number
---@return PriorityBar
function PriorityBar.new(windowWidth, windowHeight)
	local width = WIDTH * #PRIORITIES
	local left = (windowWidth - width) / 2
	local top = windowHeight - HEIGHT - BOTTOM_GAP

	local buttons = {}
	for index, entry in ipairs(PRIORITIES) do
		local bounds = Rect.new(left + (index - 1) * WIDTH, top, WIDTH, HEIGHT)
		buttons[index] = Button.new(bounds, entry.label, look.buttonColours)
	end

	local self = setmetatable({ _buttons = buttons, _bounds = Rect.new(left, top, width, HEIGHT) }, PriorityBar)
	return self --[[@as PriorityBar]]
end

--- Whether the point is on the bar, so that a click there is not one on the world
---@param self PriorityBar
---@param x number
---@param y number
---@return boolean
function PriorityBar:covers(x, y)
	return self._bounds:contains(x, y)
end

---@param self PriorityBar
---@param x number
---@param y number
---@return UnitPriority? priority The one whose button covers the point
function PriorityBar:priorityAt(x, y)
	for index, button in ipairs(self._buttons) do
		if button:contains(x, y) then
			return PRIORITIES[index].priority
		end
	end
end

--- What is written on a priority's button
---@param label string
---@param key string? The name of the input that chooses it
---@param count integer How many selected heroes are doing it
---@return string
function PriorityBar.describe(label, key, count)
	local text = key and key .. ": " .. label or label
	return count > 0 and text .. " (" .. count .. ")" or text
end

--- Highlights the priorities that selected heroes have. Those none of them can do are greyed out.
---@param self PriorityBar
---@param counts table<UnitPriority, integer> Selected heroes with each priority
---@param available table<UnitPriority, boolean> Those some selected hero can do
---@param keys table<UnitPriority, string> The name of the input for each priority
---@param mouseX number
---@param mouseY number
function PriorityBar:draw(counts, available, keys, mouseX, mouseY)
	for index, button in ipairs(self._buttons) do
		local entry = PRIORITIES[index]
		local count = counts[entry.priority] or 0
		local disabled = not available[entry.priority]
		button:setLabel(PriorityBar.describe(entry.label, keys[entry.priority], count))
		button:draw(count > 0 or (not disabled and button:contains(mouseX, mouseY)), disabled)
	end
end

return PriorityBar
