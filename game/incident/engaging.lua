local Attack = require("game.incident.attack")
local class = require("core.class")

--- The attack and block actions: going after an enemy, to hit them or to stand guard against them
---@class Engaging : Action
---@field _navigator Navigator
---@field _visibility Visibility
---@field _random fun(): number Decides whether attacks are avoided
---@field _strikes boolean Whether it hits them. Blocking itself happens as the unit is hit.
local Engaging = class()

---@param navigator Navigator
---@param visibility Visibility
---@param random fun(): number From 0 up to 1, as math.random gives
---@param strikes boolean
---@return Engaging
function Engaging.new(navigator, visibility, random, strikes)
	local self = { _navigator = navigator, _visibility = visibility, _random = random, _strikes = strikes }
	return setmetatable(self, Engaging) --[[@as Engaging]]
end

--- The enemy with the shortest walk to it, if any is within sight and in a revealed room
---@param self Engaging
---@param unit Unit
---@param enemies Unit[]
---@return Unit?
function Engaging:_nearestInSight(unit, enemies)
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

--- The enemy to hit without leaving its path: the ordered one if it is next to the unit, or else any
--- that is
---@param self Engaging
---@param unit Unit
---@param enemies Unit[]
---@return Unit?
function Engaging:_inReach(unit, enemies)
	local ordered = unit:getOrderedTarget()
	if ordered and self._navigator:inReach(unit, ordered) then
		return ordered
	end

	for _, enemy in ipairs(enemies) do
		local seen = enemy:isAlive() and self._visibility:isRevealed(enemy:getPosition():xy())
		if seen and self._navigator:inReach(unit, enemy) then
			return enemy
		end
	end
end

--- The ordered enemy, or else the nearest in sight
---@param self Engaging
---@param unit Unit
---@param _friends Unit[]
---@param enemies Unit[]
---@param inPassing boolean? Only one to act on without stopping, so none when it does not strike
---@return Unit?
function Engaging:choose(unit, _friends, enemies, inPassing)
	if not inPassing then
		return unit:getOrderedTarget() or self:_nearestInSight(unit, enemies)
	end

	if self._strikes then
		return self:_inReach(unit, enemies)
	end
end

--- Goes to the enemy, and hits them once next to them
---@param self Engaging
---@param unit Unit
---@param target Unit
---@param _friends Unit[]
---@param enemies Unit[]
---@return CombatEvent? event
---@return Unit? blocker An enemy that is in the only way to the target
function Engaging:perform(unit, target, _friends, enemies)
	-- A unit that has chased someone sets off home without resting first
	local patrol = unit:getPatrol()
	if patrol then
		patrol:rest(0)
	end

	-- A step under way is finished before anything else
	if unit:getPath()[1] then
		local passed = self:choose(unit, _friends, enemies, true)
		if passed then
			return Attack.make(unit, passed, self._random)
		end
	elseif not self._navigator:inReach(unit, target) then
		return nil, self._navigator:stepTowards(unit, target)
	elseif self._strikes then
		return Attack.make(unit, target, self._random)
	end
end

return Engaging
