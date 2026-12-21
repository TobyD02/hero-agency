local class = require("core.class")

--- Chooses what a unit does each moment, by itself or under an attack or save order
---@class Behaviour
---@field _navigator Navigator
---@field _visibility Visibility
---@field _healing Healing
---@field _patrol Patrol
---@field _random fun(): number Decides whether attacks are avoided
local Behaviour = class()

---@param navigator Navigator
---@param visibility Visibility
---@param healing Healing
---@param patrol Patrol
---@param random fun(): number From 0 up to 1, as math.random gives
---@return Behaviour
function Behaviour.new(navigator, visibility, healing, patrol, random)
	local self = {
		_navigator = navigator,
		_visibility = visibility,
		_healing = healing,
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

--- Goes to the civilian, then saves them
---@param self Behaviour
---@param hero Unit
---@param civilian Civilian
---@param dt number
function Behaviour:_rescue(hero, civilian, dt)
	-- A step under way is finished before anything else
	if hero:getPath()[1] then
		return
	end

	if self._navigator:inReach(hero, civilian) then
		civilian:save(hero, dt)
	else
		self._navigator:stepTowards(hero, civilian)
	end
end

--- What a unit does by itself or under an attack or save order. A move order comes before both.
---@param self Behaviour
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@param dt number
---@return CombatEvent? event What it did to another unit or itself, if anything
function Behaviour:act(unit, friends, enemies, dt)
	if not unit:isAlive() or unit:isUnderMoveOrder() then
		return
	end

	local civilian = unit:getRescue()
	if civilian then
		self:_rescue(unit, civilian, dt)
		return
	end

	if unit:getAction() == "heal" then
		return self._healing:tend(unit, friends, dt)
	end

	local target = unit:getOrderedTarget() or self:_nearestInSight(unit, enemies)

	-- A unit that has chased someone sets off home without resting first
	local patrol = unit:getPatrol()
	if target and patrol then
		patrol:rest(0)
	end

	-- A step under way is finished before anything else
	if unit:getPath()[1] then
		return
	end

	if not target then
		self._patrol:walk(unit, dt)
	elseif not self._navigator:inReach(unit, target) then
		self._navigator:stepTowards(unit, target)
	elseif unit:getAction() == "attack" then
		return unit:attack(target, self._random)
	end
end

return Behaviour
