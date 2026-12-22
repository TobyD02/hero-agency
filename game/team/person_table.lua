local class = require("core.class")
local look = require("game.config.look")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local abilities = require("game.content.abilities")
local Growth = require("game.people.growth")
local Roles = require("game.people.roles")
local statList = require("game.people.stats")

---@class PersonRow
---@field person Person
---@field status string
---@field statusColour Colour?
---@field action string What the row's button says
---@field disabled boolean? The button can't be used
---@field extra string? What a second button says, if the row has one
---@field marked boolean? Picked out, such as for being chosen

--- People listed with their stats and abilities, a button for each, a page at a time
---@class PersonTable
---@field _bounds Rect
---@field _rows PersonRow[]
---@field _page integer From 1
---@field _previous Button
---@field _next Button
local PersonTable = class()

local HEADER_HEIGHT = 20
--- Enough for two lines of abilities, or a name and a role
local ROW_HEIGHT = 36
local FOOTER_HEIGHT = 28
local NAME_WIDTH = 130
local LEVEL_WIDTH = 40
local STAT_WIDTH = 34
local STATUS_WIDTH = 180
local ACTION_WIDTH = 90
local ACTION_HEIGHT = 26
local PAGE_BUTTON_WIDTH = 90
local GAP = 8
local ROW_LINE = { 0.25, 0.25, 0.3 }

--- The names of the abilities that set someone apart
---@param person Person
---@return string
function PersonTable.describeAbilities(person)
	local names = {}
	for _, id in ipairs(Growth.extraAbilities(person)) do
		table.insert(names, abilities[id].name)
	end

	return table.concat(names, ", ")
end

---@param bounds Rect
---@return PersonTable
function PersonTable.new(bounds)
	local self = setmetatable({ _bounds = bounds, _rows = {}, _page = 1 }, PersonTable) --[[@as PersonTable]]
	self:setBounds(bounds)
	return self
end

---@param self PersonTable
---@param bounds Rect
function PersonTable:setBounds(bounds)
	self._bounds = bounds
	local x, y, width, height = bounds:getValues()
	local top = y + height - FOOTER_HEIGHT
	local previous = Rect.new(x, top, PAGE_BUTTON_WIDTH, FOOTER_HEIGHT)
	local next = Rect.new(x + width - PAGE_BUTTON_WIDTH, top, PAGE_BUTTON_WIDTH, FOOTER_HEIGHT)
	self._previous = Button.new(previous, "Previous", look.buttonColours)
	self._next = Button.new(next, "Next", look.buttonColours)
	self:setRows(self._rows)
end

---@param self PersonTable
---@return integer
function PersonTable:_perPage()
	local _, _, _, height = self._bounds:getValues()
	return math.max(1, math.floor((height - HEADER_HEIGHT - FOOTER_HEIGHT) / ROW_HEIGHT))
end

---@param self PersonTable
---@return integer
function PersonTable:_pages()
	return math.max(1, math.ceil(#self._rows / self:_perPage()))
end

--- Lists these, staying on the same page if there still is one
---@param self PersonTable
---@param rows PersonRow[]
function PersonTable:setRows(rows)
	self._rows = rows
	self._page = math.min(self._page, self:_pages())
end

---@param self PersonTable
---@param step integer 1 for the next page and -1 for the one before
function PersonTable:turnPage(step)
	self._page = math.max(1, math.min(self:_pages(), self._page + step))
end

---@param self PersonTable
---@param place integer The place on the page, from 1
---@return Rect
function PersonTable:_actionBounds(place)
	local x, y, width = self._bounds:getValues()
	local top = y + HEADER_HEIGHT + (place - 1) * ROW_HEIGHT + (ROW_HEIGHT - ACTION_HEIGHT) / 2
	return Rect.new(x + width - ACTION_WIDTH, top, ACTION_WIDTH, ACTION_HEIGHT)
end

--- The rows on the page shown, each with its place there
---@param self PersonTable
---@return fun(): integer?, PersonRow?
function PersonTable:_shown()
	local before = (self._page - 1) * self:_perPage()
	local place = 0
	return function()
		place = place + 1
		local row = place <= self:_perPage() and self._rows[before + place]
		if row then
			return place, row
		end
	end
end

--- Where a row's second button goes, to the left of the first
---@param self PersonTable
---@param place integer
---@return Rect
function PersonTable:_extraBounds(place)
	local x, y, width, height = self:_actionBounds(place):getValues()
	return Rect.new(x - width - GAP, y, width, height)
end

--- The row whose second button is at a point
---@param self PersonTable
---@param x number
---@param y number
---@return PersonRow?
function PersonTable:extraAt(x, y)
	for place, row in self:_shown() do
		if row.extra and self:_extraBounds(place):contains(x, y) then
			return row
		end
	end
end

--- The row whose button is at a point, unless it can't be used
---@param self PersonTable
---@param x number
---@param y number
---@return PersonRow?
function PersonTable:actionAt(x, y)
	for place, row in self:_shown() do
		if not row.disabled and self:_actionBounds(place):contains(x, y) then
			return row
		end
	end
end

--- Turns the page if a page button is at a point
---@param self PersonTable
---@param x number
---@param y number
---@return boolean turned
function PersonTable:pageAt(x, y)
	if self:_pages() == 1 then
		return false
	end

	local step = self._previous:contains(x, y) and -1 or self._next:contains(x, y) and 1
	if not step then
		return false
	end

	self:turnPage(step)
	return true
end

---@param self PersonTable
---@param mouseX number In the UI's coordinates
---@param mouseY number
function PersonTable:draw(mouseX, mouseY)
	local x, y, width, height = self._bounds:getValues()
	local levelLeft = x + NAME_WIDTH
	local statsLeft = levelLeft + LEVEL_WIDTH
	local statusLeft = statsLeft + #statList * STAT_WIDTH
	local abilitiesLeft = statusLeft + STATUS_WIDTH
	local abilitiesWidth = x + width - ACTION_WIDTH * 2 - GAP * 2 - abilitiesLeft
	local textTop = (ROW_HEIGHT - love.graphics.getFont():getHeight()) / 2

	love.graphics.setColor(look.highlightColour)
	love.graphics.print("Name", x, y)
	love.graphics.print("Lvl", levelLeft, y)
	for index, stat in ipairs(statList) do
		love.graphics.print(stat.short, statsLeft + (index - 1) * STAT_WIDTH, y)
	end
	love.graphics.print("Status", statusLeft, y)
	love.graphics.print("Abilities", abilitiesLeft, y)

	for place, row in self:_shown() do
		local person = row.person
		local top = y + HEADER_HEIGHT + (place - 1) * ROW_HEIGHT
		love.graphics.setColor(ROW_LINE)
		love.graphics.line(x, top, x + width, top)

		love.graphics.setColor(row.marked and look.highlightColour or look.textColour)
		local nameTop = top + ROW_HEIGHT / 2 - love.graphics.getFont():getHeight()
		love.graphics.print(person.firstName .. " " .. person.lastName, x, nameTop)
		love.graphics.setColor(look.textColour)
		love.graphics.print(Roles.suggest(person.stats, person.abilities).label, x, top + ROW_HEIGHT / 2)
		love.graphics.print(tostring(person.level), levelLeft, top + textTop)
		for index, stat in ipairs(statList) do
			love.graphics.print(tostring(person.stats[stat.name]), statsLeft + (index - 1) * STAT_WIDTH, top + textTop)
		end
		local listed = PersonTable.describeAbilities(person)
		local font = love.graphics.getFont()
		local _, lines = font:getWrap(listed, abilitiesWidth)
		local listTop = top + (ROW_HEIGHT - #lines * font:getHeight()) / 2
		love.graphics.printf(listed, abilitiesLeft, listTop, abilitiesWidth)
		love.graphics.setColor(row.statusColour or look.textColour)
		love.graphics.print(row.status, statusLeft, top + textTop)

		local button = Button.new(self:_actionBounds(place), row.action, look.buttonColours)
		button:draw(not row.disabled and button:contains(mouseX, mouseY), row.disabled)
		if row.extra then
			local extra = Button.new(self:_extraBounds(place), row.extra, look.buttonColours)
			extra:draw(extra:contains(mouseX, mouseY))
		end
	end

	if self:_pages() > 1 then
		self._previous:draw(self._previous:contains(mouseX, mouseY), self._page == 1)
		self._next:draw(self._next:contains(mouseX, mouseY), self._page == self:_pages())
		love.graphics.setColor(look.textColour)
		local footer = y + height - FOOTER_HEIGHT + (FOOTER_HEIGHT - love.graphics.getFont():getHeight()) / 2
		love.graphics.printf("Page " .. self._page .. " of " .. self:_pages(), x, footer, width, "center")
	end
end

return PersonTable
