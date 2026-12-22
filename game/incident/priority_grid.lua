local class = require("core.class")
local content = require("game.content.tactics")
local look = require("game.config.look")
local Roles = require("game.people.roles")
local Rect = require("core.math.rect")

--- The grid of every hero's priorities, in the middle of the window, in UI coordinates: a row for
--- each hero, with their role, and a column for each action
---@class PriorityGrid
---@field _left number
---@field _top number
---@field _rows integer
local PriorityGrid = class()

---@class PriorityGridCell
---@field row integer
---@field action ActionId

local NAME_WIDTH = 110
local ROLE_WIDTH = 60
local CELL_WIDTH = 56
local ROW_HEIGHT = 28
local HEADER_HEIGHT = 24
local HINT_HEIGHT = 22
local PADDING = 10
local CELL_INSET = 2
local WIDTH = PADDING * 2 + NAME_WIDTH + ROLE_WIDTH + CELL_WIDTH * #content.actions
local PANEL_COLOUR = { 0.08, 0.08, 0.1 }
local CELL_COLOUR = { 0.14, 0.14, 0.16 }
local CELL_HOVER_COLOUR = { 0.3, 0.27, 0.16 }
local CLOSED_COLOUR = { 0.45, 0.45, 0.45 }
local HINT = "Click to change, shift click to go back. 1 is highest."

---@param rows integer How many heroes it lists
---@return number
local function heightFor(rows)
	return PADDING * 2 + HEADER_HEIGHT + ROW_HEIGHT * rows + HINT_HEIGHT
end

---@param windowWidth number
---@param windowHeight number
---@param rows integer How many heroes it lists
---@return PriorityGrid
function PriorityGrid.new(windowWidth, windowHeight, rows)
	local self = { _left = (windowWidth - WIDTH) / 2, _top = (windowHeight - heightFor(rows)) / 2, _rows = rows }
	return setmetatable(self, PriorityGrid) --[[@as PriorityGrid]]
end

--- The priority a click changes one to: off, then 1 to 4, then off again
---@param priority integer? Nil for off
---@param back boolean? Whether to go the other way round
---@return integer?
function PriorityGrid.next(priority, back)
	if back then
		if not priority then
			return content.lowest
		end
		return priority > content.highest and priority - 1 or nil
	end

	if not priority then
		return content.highest
	end
	return priority < content.lowest and priority + 1 or nil
end

---@param self PriorityGrid
---@param row integer
---@param column integer
---@return Rect
function PriorityGrid:cellBounds(row, column)
	local x = self._left + PADDING + NAME_WIDTH + ROLE_WIDTH + (column - 1) * CELL_WIDTH
	local y = self._top + PADDING + HEADER_HEIGHT + (row - 1) * ROW_HEIGHT
	return Rect.new(x + CELL_INSET, y + CELL_INSET, CELL_WIDTH - CELL_INSET * 2, ROW_HEIGHT - CELL_INSET * 2)
end

--- Whether the point is anywhere on the grid
---@param self PriorityGrid
---@param x number
---@param y number
---@return boolean
function PriorityGrid:covers(x, y)
	return Rect.new(self._left, self._top, WIDTH, heightFor(self._rows)):contains(x, y)
end

---@param self PriorityGrid
---@param x number
---@param y number
---@return PriorityGridCell?
function PriorityGrid:cellAt(x, y)
	for row = 1, self._rows do
		for column, action in ipairs(content.actions) do
			if self:cellBounds(row, column):contains(x, y) then
				return { row = row, action = action.id }
			end
		end
	end
end

---@param bounds Rect
---@param text string
---@param colour Colour
local function write(bounds, text, colour)
	local x, y, width, height = bounds:getValues()
	love.graphics.setColor(colour)
	love.graphics.printf(text, x, y + (height - love.graphics.getFont():getHeight()) / 2, width, "center")
end

--- A cell whose action its hero has no means for is greyed
---@param self PriorityGrid
---@param heroes Unit[] One to a row
---@param mouseX number
---@param mouseY number
function PriorityGrid:draw(heroes, mouseX, mouseY)
	local height = heightFor(self._rows)
	love.graphics.setColor(PANEL_COLOUR)
	love.graphics.rectangle("fill", self._left, self._top, WIDTH, height)
	love.graphics.setColor(look.buttonColours.line)
	love.graphics.rectangle("line", self._left, self._top, WIDTH, height)

	local nameLeft = self._left + PADDING
	local roleLeft = nameLeft + NAME_WIDTH
	write(Rect.new(roleLeft, self._top + PADDING, ROLE_WIDTH, HEADER_HEIGHT), "Role", look.highlightColour)
	for column, action in ipairs(content.actions) do
		local x = roleLeft + ROLE_WIDTH + (column - 1) * CELL_WIDTH
		write(Rect.new(x, self._top + PADDING, CELL_WIDTH, HEADER_HEIGHT), action.label, look.highlightColour)
	end

	for row, hero in ipairs(heroes) do
		local y = self._top + PADDING + HEADER_HEIGHT + (row - 1) * ROW_HEIGHT
		local name = hero:isAlive() and hero:getName() or hero:getName() .. " (down)"
		write(Rect.new(nameLeft, y, NAME_WIDTH, ROW_HEIGHT), name, hero:isAlive() and look.textColour or CLOSED_COLOUR)
		local role = Roles.get(hero:getAttributes():getCharacter().role).label
		write(Rect.new(roleLeft, y, ROLE_WIDTH, ROW_HEIGHT), role, hero:isAlive() and look.textColour or CLOSED_COLOUR)

		for column, action in ipairs(content.actions) do
			local bounds = self:cellBounds(row, column)
			local cx, cy, cw, ch = bounds:getValues()
			local open = hero:getTactics():isOpen(action.id)
			love.graphics.setColor(bounds:contains(mouseX, mouseY) and CELL_HOVER_COLOUR or CELL_COLOUR)
			love.graphics.rectangle("fill", cx, cy, cw, ch)
			love.graphics.setColor(CLOSED_COLOUR)
			love.graphics.rectangle("line", cx, cy, cw, ch)
			local priority = hero:getTactics():get(action.id)
			write(bounds, priority and tostring(priority) or "-", open and priority and look.textColour or CLOSED_COLOUR)
		end
	end

	love.graphics.setColor(look.textColour)
	love.graphics.printf(HINT, self._left, self._top + height - HINT_HEIGHT - PADDING / 2, WIDTH, "center")
end

return PriorityGrid
