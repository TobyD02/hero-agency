local class = require("core.class")
local AbilityBar = require("game.incident.ability_bar")
local PriorityBar = require("game.incident.priority_bar")

--- The controls for what the selected heroes do, in UI coordinates: the priority bar, and above it
--- the abilities of a hero selected on their own
---@class Controls
---@field _incident Incident
---@field _priorityBar PriorityBar
---@field _abilityBar AbilityBar
local Controls = class()

---@param incident Incident
---@param windowWidth number
---@param windowHeight number
---@return Controls
function Controls.new(incident, windowWidth, windowHeight)
	local self = setmetatable({
		_incident = incident,
		_priorityBar = PriorityBar.new(windowWidth, windowHeight),
		_abilityBar = AbilityBar.new(windowWidth, windowHeight),
	}, Controls)
	return self --[[@as Controls]]
end

--- The abilities of the hero selected, if there is just one
---@param self Controls
---@return Loadout?
function Controls:_shownLoadout()
	local selected = self._incident:getSelected()
	if #selected == 1 and selected[1]:isAlive() then
		return selected[1]:getLoadout()
	end
end

---@param self Controls
---@param x number
---@param y number
---@return AbilityId?
function Controls:_abilityAt(x, y)
	local loadout = self:_shownLoadout()
	return loadout and self._abilityBar:abilityAt(loadout:getAll(), x, y)
end

--- Whether the point is on a control, so that a click there is not one on the world
---@param self Controls
---@param x number
---@param y number
---@return boolean
function Controls:covers(x, y)
	return self._priorityBar:covers(x, y) or self:_abilityAt(x, y) ~= nil
end

--- Does what the control at the point is for
---@param self Controls
---@param x number
---@param y number
---@return boolean used Whether there was one
function Controls:click(x, y)
	local ability = self:_abilityAt(x, y)
	if ability then
		self._incident:chooseAbility(ability)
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

	local loadout = self:_shownLoadout()
	if loadout then
		self._abilityBar:draw(loadout, mouseX, mouseY)
	end
end

return Controls
