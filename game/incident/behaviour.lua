local Attack = require("game.incident.attack")
local class = require("core.class")

--- One thing a unit can be doing. Another is another of these, listed in content/tactics.lua.
---@class Action
---@field actsOnTheWay boolean? Whether, on the way to its target, the unit does what it can in passing
---@field choose fun(self: Action, unit: Unit, friends: Unit[], enemies: Unit[], inPassing: boolean?): any What there is to do it to, if anything. In passing means without leaving its path.
---@field perform fun(self: Action, unit: Unit, target: any, friends: Unit[], enemies: Unit[], dt: number): CombatEvent?, Unit?

--- Chooses what a unit does each moment: the first action in its list with something to do, after
--- any order
---@class Behaviour
---@field _actions table<ActionId, Action>
---@field _navigator Navigator
---@field _follow Healing Finds whom a supporting unit with nothing to do stays near
---@field _patrol Patrol
---@field _random fun(): number Decides whether attacks are avoided
local Behaviour = class()

---@param actions table<ActionId, Action>
---@param navigator Navigator
---@param follow Healing
---@param patrol Patrol
---@param random fun(): number From 0 up to 1, as math.random gives
---@return Behaviour
function Behaviour.new(actions, navigator, follow, patrol, random)
	local self = {
		_actions = actions,
		_navigator = navigator,
		_follow = follow,
		_patrol = patrol,
		_random = random,
	}
	return setmetatable(self, Behaviour) --[[@as Behaviour]]
end

--- What a unit can do without leaving its path: the first in its list with something in reach
---@param self Behaviour
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@param dt number
---@return CombatEvent? event
function Behaviour:_actInPassing(unit, friends, enemies, dt)
	for _, id in ipairs(unit:getTactics():getActions()) do
		local action = self._actions[id] --[[@as Action]]
		local target = action:choose(unit, friends, enemies, true)
		if target then
			local event = action:perform(unit, target, friends, enemies, dt)
			return event
		end
	end

	unit:setPatient(nil)
end

--- Attacks an enemy that is in the way, switching to an attack if a block was in use. A unit that is
--- blocking to fight carries on doing so.
---@param self Behaviour
---@param unit Unit
---@param blocker Unit?
---@return CombatEvent? event
function Behaviour:_breakThrough(unit, blocker)
	if not blocker or unit:isGuarding() or not self._navigator:inReach(unit, blocker) then
		return
	end

	if unit:getLoadout():getFighting().kind == "defensive" then
		unit:getLoadout():chooseAttack()
	end
	return Attack.make(unit, blocker, self._random)
end

--- What a unit does with nothing in its list to do: a supporting one stays near a friend, and any
--- other patrols
---@param self Behaviour
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@param dt number
---@return CombatEvent? event
function Behaviour:_wait(unit, friends, enemies, dt)
	unit:setPatient(nil)

	if unit:getTactics():isSupporting() then
		local friend = self._follow:nearestToFollow(unit, friends)
		if friend and not unit:getPath()[1] and not self._navigator:inReach(unit, friend) then
			return self:_breakThrough(unit, self._navigator:stepTowards(unit, friend))
		end
	elseif unit:getPath()[1] then
		return self:_actInPassing(unit, friends, enemies, dt)
	else
		self._patrol:walk(unit, dt)
	end
end

--- What a unit does by itself or under an order. Under a move order it only acts in passing, on what
--- is next to it. A save order comes before its list.
---@param self Behaviour
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@param dt number
---@return CombatEvent? event What it did to another unit or itself, if anything
function Behaviour:act(unit, friends, enemies, dt)
	if not unit:isAlive() then
		return
	end

	if unit:isUnderMoveOrder() then
		return self:_actInPassing(unit, friends, enemies, dt)
	end

	local actions = unit:getTactics():getActions()
	if unit:getRescue() and not unit:getTactics():lists("save") then
		table.insert(actions, 1, "save")
	end

	for _, id in ipairs(actions) do
		local action = self._actions[id] --[[@as Action]]
		local target = action:choose(unit, friends, enemies)
		if target then
			if action.actsOnTheWay and unit:getPath()[1] then
				return self:_actInPassing(unit, friends, enemies, dt)
			end
			local event, blocker = action:perform(unit, target, friends, enemies, dt)
			return event or self:_breakThrough(unit, blocker)
		end
	end

	return self:_wait(unit, friends, enemies, dt)
end

return Behaviour
