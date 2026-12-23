local class = require("core.class")

--- Gives every unit its moment: acting on the enemies its team can see, then moving
---@class Turns
---@field _behaviour Behaviour
---@field _visibility Visibility What the heroes see
---@field _teams Sightings[] The heroes' first
local Turns = class()

---@param behaviour Behaviour
---@param visibility Visibility
---@param teams Sightings[]
---@return Turns
function Turns.new(behaviour, visibility, teams)
	local self = { _behaviour = behaviour, _visibility = visibility, _teams = teams }
	return setmetatable(self, Turns) --[[@as Turns]]
end

--- Whether the player may be told of it: it must not give away anyone out of sight
---@param self Turns
---@param event CombatEvent
---@return boolean
function Turns:_isShown(event)
	for _, unit in ipairs(event.targets or { event.target }) do
		if not self._visibility:isShown(unit) then
			return false
		end
	end

	return self._visibility:isShown(event.by)
end

--- Each sees to those of its own team only
---@param self Turns
---@param team Sightings
---@param dt number
---@param events CombatEvent[] Added to
function Turns:_act(team, dt, events)
	local units = team:getMembers()
	for _, unit in ipairs(units) do
		local event = self._behaviour:act(unit, units, team:getSeen(), dt)
		if event and self:_isShown(event) then
			table.insert(events, event)
		end
	end
end

---@param self Turns
---@param dt number
---@param events CombatEvent[] What units did to each other is added to this
function Turns:take(dt, events)
	for _, team in ipairs(self._teams) do
		self:_act(team, dt, events)
	end

	for _, team in ipairs(self._teams) do
		for _, unit in ipairs(team:getMembers()) do
			if unit:isAlive() then
				unit:update(dt)
			end
		end
	end
end

--- Has every team look again, once everyone has moved
---@param self Turns
function Turns:look()
	for _, team in ipairs(self._teams) do
		team:update()
	end
end

return Turns
