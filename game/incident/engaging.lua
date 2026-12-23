local Attack = require("game.incident.attack")
local class = require("core.class")
local Pursuit = require("game.incident.pursuit")

--- The attack and block actions: going after an enemy, to hit them or to stand guard against them.
--- One gone after who is out of sight is followed to where they were last seen.
---@class Engaging : Action
---@field _navigator Navigator
---@field _random fun(): number Decides whether attacks are avoided
---@field _taunts Taunts
---@field _targeting Targeting
---@field _pursuit Pursuit
---@field _strikes boolean Whether it hits them. Blocking itself happens as the unit is hit.
local Engaging = class()

---@param navigator Navigator
---@param random fun(): number From 0 up to 1, as math.random gives
---@param taunts Taunts
---@param targeting Targeting
---@param pursuit Pursuit
---@param strikes boolean
---@return Engaging
function Engaging.new(navigator, random, taunts, targeting, pursuit, strikes)
	local self = {
		_navigator = navigator,
		_random = random,
		_taunts = taunts,
		_targeting = targeting,
		_pursuit = pursuit,
		_strikes = strikes,
	}
	return setmetatable(self, Engaging) --[[@as Engaging]]
end

--- The one it has been sent after, or else the one who has taunted it
---@param self Engaging
---@param unit Unit
---@return Unit?
function Engaging:_forced(unit)
	-- A taunt does not move one who is not on auto
	return unit:getOrderedTarget() or (unit:isAuto() and self._taunts:getTaunter(unit) or nil)
end

--- The enemy to hit without leaving its path: the one it is made to go for if next to the unit, or
--- else any that is
---@param self Engaging
---@param unit Unit
---@param enemies Unit[]
---@return Unit?
function Engaging:_inReach(unit, enemies)
	local forced = self:_forced(unit)
	if forced and Pursuit.isAmong(enemies, forced) and self._navigator:inReach(unit, forced) then
		return forced
	end

	-- Not on auto, it hits nobody it was not sent after, though it guards against anyone
	if self._strikes and not unit:isAuto() then
		return
	end

	for _, enemy in ipairs(enemies) do
		if enemy:isAlive() and self._navigator:inReach(unit, enemy) then
			return enemy
		end
	end
end

--- Whether it can pay for a block, which is what gives blocking something to do
---@param unit Unit
---@return boolean
local function canBlock(unit)
	return unit:getEnergy():getUsable("block") ~= nil
end

--- The one to attack: the ordered or taunting enemy if in sight, or else whom it picks in sight, or
--- else the one it was after, while there is somewhere to look. With attack off, only the first.
---@param self Engaging
---@param unit Unit
---@param enemies Unit[]
---@return Unit?
function Engaging:_quarry(unit, enemies)
	local forced = self:_forced(unit)
	-- Whether it may go for anyone but the one it is made to
	local attacks = unit:isAuto() and unit:getTactics():lists("attack")
	if forced and (Pursuit.isAmong(enemies, forced) or not attacks and unit:getChase():lastSeen(forced)) then
		return forced
	end
	if not unit:isAuto() then
		return
	end

	local picked = self._targeting:choose(unit, enemies)
	if picked then
		return picked
	end

	local chase = unit:getChase()
	local remembered = forced or (attacks and chase:getQuarry()) or nil
	if remembered and chase:lastSeen(remembered) then
		return remembered
	end
end

--- To attack, see _quarry. To block, an enemy next to the unit.
---@param self Engaging
---@param unit Unit
---@param _friends Unit[]
---@param enemies Unit[]
---@param inPassing boolean? Only one to act on without stopping
---@return Unit?
function Engaging:choose(unit, _friends, enemies, inPassing)
	if not self._strikes then
		return canBlock(unit) and self:_inReach(unit, enemies) or nil
	end

	if inPassing then
		return self:_inReach(unit, enemies)
	end
	return self:_quarry(unit, enemies)
end

--- To attack, goes to the enemy and hits them once next to them, or to where they were last seen. A
--- block is taken next to them already, and does its work as the unit is hit.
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
		patrol:hurry(unit)
	end

	if not self._strikes then
		return
	end

	local chase = unit:getChase()
	local inSight = Pursuit.isAmong(enemies, target)
	chase:seek(not inSight and target or nil)
	-- What it hits while passing under a move order is not followed afterwards
	if not unit:isUnderMoveOrder() then
		chase:after(target)
	end

	-- A step under way is finished before anything else
	if unit:getPath()[1] then
		local passed = self:choose(unit, _friends, enemies, true)
		if passed then
			return Attack.make(unit, passed, self._random)
		end
	elseif not inSight then
		return nil, self._pursuit:go(unit, target)
	elseif not self._navigator:inReach(unit, target) then
		return nil, self._navigator:stepTowards(unit, target)
	else
		return Attack.make(unit, target, self._random)
	end
end

return Engaging
