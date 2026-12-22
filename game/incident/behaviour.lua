local Attack = require("game.incident.attack")
local class = require("core.class")

--- Chooses what a unit does each moment, by itself or under an attack or save order
---@class Behaviour
---@field _navigator Navigator
---@field _visibility Visibility
---@field _healing Healing
---@field _rescuing Rescuing
---@field _patrol Patrol
---@field _random fun(): number Decides whether attacks are avoided
local Behaviour = class()

---@param navigator Navigator
---@param visibility Visibility
---@param healing Healing
---@param rescuing Rescuing
---@param patrol Patrol
---@param random fun(): number From 0 up to 1, as math.random gives
---@return Behaviour
function Behaviour.new(navigator, visibility, healing, rescuing, patrol, random)
	local self = {
		_navigator = navigator,
		_visibility = visibility,
		_healing = healing,
		_rescuing = rescuing,
		_patrol = patrol,
		_random = random,
	}
	return setmetatable(self, Behaviour) --[[@as Behaviour]]
end

--- The enemy with the shortest walk to it, if any is within sight and in a revealed room
---@param self Behaviour
---@param unit Unit
---@param enemies Unit[]
---@return Unit?
function Behaviour:_nearestInSight(unit, enemies)
	local best, bestLength = nil, unit:getSight()

	for _, enemy in ipairs(enemies) do
		local seen = enemy:isAlive() and self._visibility:isRevealed(enemy:getPosition():xy())
		local length = seen and self._navigator:walkingDistance(unit, enemy, bestLength)
		if length then
			best, bestLength = enemy, length
		end
	end

	return best
end

--- Attacks an enemy next to the unit without leaving its path: the ordered one if it is, or else
--- any. Nothing if it is blocking.
---@param self Behaviour
---@param unit Unit
---@param enemies Unit[]
---@return CombatEvent? event
function Behaviour:_strikeInReach(unit, enemies)
	if unit:isGuarding() then
		return
	end

	local target = unit:getOrderedTarget()
	if not (target and self._navigator:inReach(unit, target)) then
		target = nil
		for _, enemy in ipairs(enemies) do
			local seen = enemy:isAlive() and self._visibility:isRevealed(enemy:getPosition():xy())
			if seen and self._navigator:inReach(unit, enemy) then
				target = enemy
				break
			end
		end
	end

	if target then
		return Attack.make(unit, target, self._random)
	end
end

--- What a unit can do on the move: support whoever is next to it, if that is its priority, or else
--- attack
---@param self Behaviour
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@param dt number
---@return CombatEvent? event
function Behaviour:_actInPassing(unit, friends, enemies, dt)
	if unit:getPriority() == "support" then
		return self._healing:tendInReach(unit, friends, dt)
	end

	return self:_strikeInReach(unit, enemies)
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

--- What a unit does by itself or under an order. Under a move order it only acts in passing, on what
--- is next to it.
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

	-- With nobody to save, a unit whose priority that is fights
	local civilian = self._rescuing:choose(unit)
	if civilian then
		-- Only the way there leaves room for anything else: saving takes all of its attention
		if unit:getPath()[1] then
			return self:_actInPassing(unit, friends, enemies, dt)
		end
		return self:_breakThrough(unit, self._rescuing:save(unit, civilian, dt))
	end

	if unit:getPriority() == "support" then
		local event, blocker = self._healing:tend(unit, friends, dt)
		return event or self:_breakThrough(unit, blocker)
	end

	local target = unit:getOrderedTarget() or self:_nearestInSight(unit, enemies)

	-- A unit that has chased someone sets off home without resting first
	local patrol = unit:getPatrol()
	if target and patrol then
		patrol:rest(0)
	end

	-- A step under way is finished before anything else
	if unit:getPath()[1] then
		return self:_strikeInReach(unit, enemies)
	end

	if not target then
		self._patrol:walk(unit, dt)
	elseif not self._navigator:inReach(unit, target) then
		return self:_breakThrough(unit, self._navigator:stepTowards(unit, target))
	elseif not unit:isGuarding() then
		return Attack.make(unit, target, self._random)
	end
end

return Behaviour
