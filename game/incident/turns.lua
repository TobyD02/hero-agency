local class = require("core.class")

--- Gives every unit its moment: acting on the enemies its team, or a hero's group, can see, then moving
---@class Turns
---@field _behaviour Behaviour
---@field _visibility Visibility What the heroes see
---@field _teams Sightings[] The heroes' first
---@field _threats Threats
---@field _makingRoom MakingRoom
---@field _groupSight GroupSight
local Turns = class()

--- What it is to attack, which gives a sneaking unit away
---@type table<string, boolean>
local ATTACKS = { hit = true, miss = true, blocked = true }

---@param behaviour Behaviour
---@param visibility Visibility
---@param teams Sightings[]
---@param threats Threats
---@param makingRoom MakingRoom
---@param groupSight GroupSight
---@return Turns
function Turns.new(behaviour, visibility, teams, threats, makingRoom, groupSight)
	local self = {
		_behaviour = behaviour,
		_visibility = visibility,
		_teams = teams,
		_threats = threats,
		_makingRoom = makingRoom,
		_groupSight = groupSight,
	}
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

---@param unit Unit
---@return CombatEvent
local function noticed(unit)
	return { kind = "noticed", by = unit, target = unit, ability = "", amount = 0 }
end

--- An attack is seen by every enemy team with a line of sight to whoever made it
---@param self Turns
---@param own Sightings The attacker's
---@param attacker Unit
---@param events CombatEvent[] Added to if it gives them away
function Turns:_giveAway(own, attacker, events)
	local found = false
	for _, team in ipairs(self._teams) do
		if team ~= own then
			found = team:giveAway(attacker) or found
		end
	end
	if found then
		table.insert(events, noticed(attacker))
	end
end

--- Notes that someone is under attack, if their team can see who did it
---@param self Turns
---@param event CombatEvent An attack
function Turns:_strike(event)
	for _, team in ipairs(self._teams) do
		for _, unit in ipairs(team:getMembers()) do
			if unit == event.target and team:sees(event.by) then
				self._threats:strike(event.target, event.by)
			end
		end
	end
end

--- Each sees to those of its own team only
---@param self Turns
---@param team Sightings
---@param dt number
---@param events CombatEvent[] Added to
function Turns:_act(team, dt, events)
	local units = team:getMembers()
	for _, unit in ipairs(units) do
		local enemies = self._groupSight:narrow(unit, team:getSeen())
		local event = self._behaviour:act(unit, units, enemies, dt)
		if event then
			-- First, so that the attack is told of even when it is what shows who made it
			local given = {}
			if ATTACKS[event.kind] then
				self:_giveAway(team, event.by, given)
				self:_strike(event)
			end
			if self:_isShown(event) then
				table.insert(events, event)
			end
			for _, more in ipairs(given) do
				table.insert(events, more)
			end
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
	-- Once everyone has decided, so that it is known who is busy and who could not get by
	self._makingRoom:make(dt)

	for _, team in ipairs(self._teams) do
		for _, unit in ipairs(team:getMembers()) do
			unit:update(dt)
		end
	end
end

--- Has every team look again, once everyone has moved
---@param self Turns
---@param dt number
---@param events CombatEvent[] Who has been noticed is added to this
function Turns:look(dt, events)
	for _, team in ipairs(self._teams) do
		for _, unit in ipairs(team:update(dt)) do
			table.insert(events, noticed(unit))
		end
	end
end

return Turns
