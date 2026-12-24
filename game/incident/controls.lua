local class = require("core.class")
local Button = require("core.ui.button")
local HeroColumn = require("game.incident.hero_column")
local HeroPanel = require("game.incident.hero_panel")
local look = require("game.config.look")
local PanelTooltip = require("game.incident.panel_tooltip")
local PortraitDrag = require("game.incident.portrait_drag")
local PortraitDragView = require("game.incident.portrait_drag_view")
local PriorityGrid = require("game.incident.priority_grid")
local Rect = require("core.math.rect")

--- The controls for what the heroes do, in UI coordinates: a panel for each hero down the side, and
--- the priority grid with the button at the bottom that opens it
---@class Controls
---@field _incident Incident
---@field _gridButton Button
---@field _grid PriorityGrid
---@field _gridOpen boolean
---@field _windowWidth number
---@field _windowHeight number
---@field _portraits table<Unit, Sprite>
---@field _members SquadMember[]
local Controls = class()

local BUTTON_WIDTH = 130
local BUTTON_HEIGHT = 40
local BOTTOM_GAP = 16
--- Behind a group's number, which is over the world
local HEADING_COLOUR = { 0.1, 0.1, 0.12 }

---@class ControlsDrag
---@field fromX number
---@field fromY number
---@field x number
---@field y number

--- Places everything by the window's size, keeping the grid open or closed
---@param self Controls
---@param windowWidth number
---@param windowHeight number
function Controls:resize(windowWidth, windowHeight)
	local top = windowHeight - BUTTON_HEIGHT - BOTTOM_GAP
	local bounds = Rect.new((windowWidth - BUTTON_WIDTH) / 2, top, BUTTON_WIDTH, BUTTON_HEIGHT)
	self._gridButton = Button.new(bounds, "Priorities", look.buttonColours)
	self._grid = PriorityGrid.new(windowWidth, windowHeight, #self._incident:getHeroes())
	self._windowWidth, self._windowHeight = windowWidth, windowHeight
end

---@param incident Incident
---@param windowWidth number
---@param windowHeight number
---@param portraits table<Unit, Sprite> Each hero's, drawn at the size they have in their panel
---@param members SquadMember[] The squad the incident was made with
---@return Controls
function Controls.new(incident, windowWidth, windowHeight, portraits, members)
	local self = setmetatable({ _incident = incident, _gridOpen = false, _portraits = portraits, _members = members }, Controls)
	self:resize(windowWidth, windowHeight)
	return self --[[@as Controls]]
end

---@param self Controls
---@return boolean
function Controls:isGridOpen()
	return self._gridOpen
end

--- Opens or closes the priority grid. Time is stopped while it is open, unless the player starts it
--- again.
---@param self Controls
function Controls:toggleGrid()
	self._gridOpen = not self._gridOpen
	if self._gridOpen then
		self._incident:getClock():hold()
	else
		self._incident:getClock():release()
	end
end

--- Where the panels are now, which goes by who is in which group
---@param self Controls
---@return HeroColumn
function Controls:_column()
	return HeroColumn.new(self._windowWidth, self._incident:getGroups():getAll())
end

--- The hero whose portrait is at the point, where the priority grid is not over it
---@param self Controls
---@param x number
---@param y number
---@return Unit?
function Controls:portraitAt(x, y)
	if not (self._gridOpen and self._grid:covers(x, y)) then
		return self:_column():portraitAt(x, y)
	end
end

--- Ends a drag: one of a portrait moves its hero to the group it is let go on
---@param self Controls
---@param fromX number
---@param fromY number
---@param x number
---@param y number
---@return boolean dragged Whether it was a portrait being dragged, moved or not
---@return boolean? moved
function Controls:drop(fromX, fromY, x, y)
	local hero = self:portraitAt(fromX, fromY)
	if not hero then
		return false
	end

	local groups = self._incident:getGroups()
	local into = PortraitDrag.into(self:_column(), groups, hero, x, y)
	if into then
		groups:move(hero, into)
	end
	return true, into ~= nil
end

--- Whether the point is on a control, so that a click there is not one on the world
---@param self Controls
---@param x number
---@param y number
---@return boolean
function Controls:covers(x, y)
	return self._gridButton:contains(x, y)
		or (self._gridOpen and self._grid:covers(x, y))
		or self:_column():covers(x, y)
end

--- Does what the control at the point is for. Anywhere on a hero's panel but its buttons selects
--- the hero, or with `add` adds them to those selected, or takes them out if they were. On the grid,
--- `add` changes a priority or reaction the other way.
---@param self Controls
---@param x number
---@param y number
---@param add boolean? Whether the click was a shift click
---@return boolean used Whether there was one
function Controls:click(x, y, add)
	-- The grid is drawn over everything else, so it comes first
	if self._gridOpen and self._grid:covers(x, y) then
		local cell = self._grid:cellAt(x, y)
		if not cell then
			return false
		end
		local hero = self._incident:getHeroes()[cell.row] --[[@as Unit]]
		if cell.action then
			local priority = PriorityGrid.next(hero:getTactics():get(cell.action), add)
			self._incident:setActionPriority(hero, cell.action, priority)
		else
			self._incident:setReaction(hero, PriorityGrid.nextReaction(hero:getTactics():getReaction(), add))
		end
		return true
	end

	if self._gridButton:contains(x, y) then
		self:toggleGrid()
		return true
	end

	local hit = self:_column():hitAt(x, y)
	if not hit then
		return false
	end
	if hit.auto then
		self._incident:toggleAuto(hit.hero)
	elseif hit.leader then
		self._incident:getGroups():toggleLeader(hit.hero)
	elseif hit.ability then
		self._incident:chooseAbility(hit.hero, hit.ability.id)
	elseif not hit.hero:isAlive() then
		return false
	elseif add then
		self._incident:toggleSelected(hit.hero)
	else
		self._incident:select(hit.hero)
	end
	return true
end

--- The panels under their groups' numbers, and the tooltip for what the pointer is over
---@param self Controls
---@param mouseX number
---@param mouseY number
---@param dragging boolean A portrait being dragged says enough, so there are no tooltips
function Controls:_drawPanels(mouseX, mouseY, dragging)
	local selected, members = {}, {}
	for _, hero in ipairs(self._incident:getSelected()) do
		selected[hero] = true
	end
	for index, hero in ipairs(self._incident:getHeroes()) do
		members[hero] = self._members[index]
	end

	local groups = self._incident:getGroups()
	local tooltip, sheet, panel
	for _, block in ipairs(self:_column():getBlocks()) do
		local x, y, width, height = block.heading:getValues()
		love.graphics.setColor(HEADING_COLOUR)
		love.graphics.rectangle("fill", x, y, width, height)
		love.graphics.setColor(look.textColour)
		love.graphics.printf("Group " .. block.number, x, y + (height - love.graphics.getFont():getHeight()) / 2, width, "center")

		local chosen, leader = groups:getChosen(block.number), groups:getLeader(block.number)
		for _, place in ipairs(block.panels) do
			local hero = place.hero
			local mark = hero == chosen and "chosen" or hero == leader and "role" or "none"
			local text, whole = HeroPanel.draw(place.layout, {
				hero = hero,
				member = members[hero],
				portrait = self._portraits[hero],
				selected = selected[hero] == true,
				response = self._incident:getResponse(hero),
				mark = mark,
				leading = hero == leader,
			}, mouseX, mouseY)
			if text then
				tooltip, sheet, panel = text, whole, place.layout.bounds
			end
		end
	end

	if tooltip and not dragging then
		PanelTooltip.draw(tooltip, sheet, panel, self._windowHeight)
	end
end

--- A portrait being dragged, over everything else
---@param self Controls
---@param drag ControlsDrag
function Controls:_drawDrag(drag)
	local hero = self:portraitAt(drag.fromX, drag.fromY)
	if not hero then
		return
	end

	local column, groups = self:_column(), self._incident:getGroups()
	local into = PortraitDrag.into(column, groups, hero, drag.x, drag.y)
	local from = groups:numberOf(hero) --[[@as integer]]
	PortraitDragView.draw(column, from, into, self._portraits[hero], drag.x, drag.y, self._windowWidth)
end

---@param self Controls
---@param gridKey string? The name of the input that opens the grid
---@param mouseX number
---@param mouseY number
---@param drag ControlsDrag? A drag under way, in UI coordinates
function Controls:draw(gridKey, mouseX, mouseY, drag)
	local dragging = drag ~= nil and self:portraitAt(drag.fromX, drag.fromY) ~= nil
	self:_drawPanels(mouseX, mouseY, dragging)

	self._gridButton:setLabel(gridKey and gridKey .. ": Priorities" or "Priorities")
	self._gridButton:draw(self._gridOpen or self._gridButton:contains(mouseX, mouseY))
	if self._gridOpen then
		self._grid:draw(self._incident:getHeroes(), mouseX, mouseY)
	end
	if drag and dragging then
		self:_drawDrag(drag)
	end
end

return Controls
