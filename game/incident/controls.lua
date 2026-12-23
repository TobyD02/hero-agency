local class = require("core.class")
local Button = require("core.ui.button")
local HeroPanel = require("game.incident.hero_panel")
local look = require("game.config.look")
local PriorityGrid = require("game.incident.priority_grid")
local Rect = require("core.math.rect")

--- The controls for what the heroes do, in UI coordinates: a panel for each hero down the side, and
--- the priority grid with the button at the bottom that opens it
---@class Controls
---@field _incident Incident
---@field _gridButton Button
---@field _grid PriorityGrid
---@field _gridOpen boolean
---@field _heroPanel HeroPanel
---@field _portraits table<Unit, Sprite>
---@field _members SquadMember[]
local Controls = class()

local BUTTON_WIDTH = 130
local BUTTON_HEIGHT = 40
local BOTTOM_GAP = 16

--- Places everything by the window's size, keeping the grid open or closed
---@param self Controls
---@param windowWidth number
---@param windowHeight number
function Controls:resize(windowWidth, windowHeight)
	local top = windowHeight - BUTTON_HEIGHT - BOTTOM_GAP
	local bounds = Rect.new((windowWidth - BUTTON_WIDTH) / 2, top, BUTTON_WIDTH, BUTTON_HEIGHT)
	self._gridButton = Button.new(bounds, "Priorities", look.buttonColours)
	self._grid = PriorityGrid.new(windowWidth, windowHeight, #self._incident:getHeroes())
	self._heroPanel = HeroPanel.new(windowWidth, windowHeight)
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

--- Whether the point is on a control, so that a click there is not one on the world
---@param self Controls
---@param x number
---@param y number
---@return boolean
function Controls:covers(x, y)
	return self._gridButton:contains(x, y)
		or (self._gridOpen and self._grid:covers(x, y))
		or self._heroPanel:covers(#self._incident:getHeroes(), x, y)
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

	local hit = self._heroPanel:hitAt(self._incident:getHeroes(), x, y)
	if not hit then
		return false
	end
	if hit.auto then
		self._incident:toggleAuto(hit.hero)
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

---@param self Controls
---@param gridKey string? The name of the input that opens the grid
---@param mouseX number
---@param mouseY number
function Controls:draw(gridKey, mouseX, mouseY)
	local selected, responses = {}, {}
	for _, hero in ipairs(self._incident:getSelected()) do
		selected[hero] = true
	end
	for _, hero in ipairs(self._incident:getHeroes()) do
		responses[hero] = self._incident:getResponse(hero)
	end
	self._heroPanel:draw(self._incident:getHeroes(), self._members, selected, self._portraits, mouseX, mouseY, responses)

	self._gridButton:setLabel(gridKey and gridKey .. ": Priorities" or "Priorities")
	self._gridButton:draw(self._gridOpen or self._gridButton:contains(mouseX, mouseY))
	if self._gridOpen then
		self._grid:draw(self._incident:getHeroes(), mouseX, mouseY)
	end
end

return Controls
