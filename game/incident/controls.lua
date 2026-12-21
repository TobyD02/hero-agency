local class = require("core.class")
local HeroPanel = require("game.incident.hero_panel")
local PriorityBar = require("game.incident.priority_bar")

--- The controls for what the heroes do, in UI coordinates: the priority bar along the bottom, and
--- a panel for each hero down the side
---@class Controls
---@field _incident Incident
---@field _priorityBar PriorityBar
---@field _heroPanel HeroPanel
---@field _portraits table<Unit, Sprite>
local Controls = class()

---@param incident Incident
---@param windowWidth number
---@param windowHeight number
---@param portraits table<Unit, Sprite> Each hero's, drawn at the size they have in their panel
---@return Controls
function Controls.new(incident, windowWidth, windowHeight, portraits)
	local self = setmetatable({
		_incident = incident,
		_priorityBar = PriorityBar.new(windowWidth, windowHeight),
		_heroPanel = HeroPanel.new(windowWidth),
		_portraits = portraits,
	}, Controls)
	return self --[[@as Controls]]
end

--- Whether the point is on a control, so that a click there is not one on the world
---@param self Controls
---@param x number
---@param y number
---@return boolean
function Controls:covers(x, y)
	return self._priorityBar:covers(x, y) or self._heroPanel:covers(#self._incident:getHeroes(), x, y)
end

--- Does what the control at the point is for. Anywhere on a hero's panel but its abilities selects
--- the hero, or with `add` adds them to those selected, or takes them out if they were.
---@param self Controls
---@param x number
---@param y number
---@param add boolean? Whether the click adds to the selection
---@return boolean used Whether there was one
function Controls:click(x, y, add)
	local hit = self._heroPanel:hitAt(self._incident:getHeroes(), x, y)
	if hit then
		if hit.ability then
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

	local priority = self._priorityBar:priorityAt(x, y)
	if priority then
		self._incident:setPriority(priority)
		return true
	end

	return false
end

---@param self Controls
---@param keys table<UnitPriority, string> The name of the input for each priority
---@param mouseX number
---@param mouseY number
function Controls:draw(keys, mouseX, mouseY)
	local counts, available = self._incident:countSelectedPriorities(), self._incident:availableSelectedPriorities()
	self._priorityBar:draw(counts, available, keys, mouseX, mouseY)

	local selected = {}
	for _, hero in ipairs(self._incident:getSelected()) do
		selected[hero] = true
	end
	self._heroPanel:draw(self._incident:getHeroes(), selected, self._portraits, mouseX, mouseY)
end

return Controls
