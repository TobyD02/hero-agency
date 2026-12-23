local class = require("core.class")

--- Gives every unit its moment: acting on the enemies it can see, then moving
---@class Turns
---@field _behaviour Behaviour
---@field _visibility Visibility What the heroes see
---@field _heroes Unit[]
---@field _villains Unit[]
local Turns = class()

---@param behaviour Behaviour
---@param visibility Visibility
---@param heroes Unit[]
---@param villains Unit[]
---@return Turns
function Turns.new(behaviour, visibility, heroes, villains)
	local self = { _behaviour = behaviour, _visibility = visibility, _heroes = heroes, _villains = villains }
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

---@param self Turns
---@param units Unit[]
---@param enemies Unit[]
---@param dt number
---@param events CombatEvent[] Added to
function Turns:_act(units, enemies, dt, events)
	for _, unit in ipairs(units) do
		local seen = {}
		for _, enemy in ipairs(enemies) do
			if self._visibility:canSee(unit, enemy) then
				table.insert(seen, enemy)
			end
		end

		local event = self._behaviour:act(unit, units, seen, dt)
		if event and self:_isShown(event) then
			table.insert(events, event)
		end
	end
end

---@param self Turns
---@param dt number
---@param events CombatEvent[] What units did to each other is added to this
function Turns:take(dt, events)
	self:_act(self._heroes, self._villains, dt, events)
	self:_act(self._villains, self._heroes, dt, events)

	for _, units in ipairs({ self._heroes, self._villains }) do
		for _, unit in ipairs(units) do
			if unit:isAlive() then
				unit:update(dt)
			end
		end
	end
end

return Turns
