local class = require("core.class")
local Log = require("core.log")
local config = require("game.config.incident")

--- The support action with a buff in use: raising a stat of one friend at a time, itself included
---@class Buffing : Action
---@field _navigator Navigator
---@field _visibility Visibility
---@field _boosts Boosts
local Buffing = class()

---@param navigator Navigator
---@param visibility Visibility
---@param boosts Boosts
---@return Buffing
function Buffing.new(navigator, visibility, boosts)
	local self = { _navigator = navigator, _visibility = visibility, _boosts = boosts }
	return setmetatable(self, Buffing) --[[@as Buffing]]
end

--- Whether there is a fight to buff anyone for
---@param self Buffing
---@param unit Unit
---@param enemies Unit[]
---@return boolean
function Buffing:_fighting(unit, enemies)
	for _, enemy in ipairs(enemies) do
		local seen = enemy:isAlive() and self._visibility:isRevealed(enemy:getPosition():xy())
		if seen and self._navigator:walkingDistance(unit, enemy, config.buffEnemyWithin) then
			return true
		end
	end

	return false
end

--- The nearest friend in reach who lacks the buff and would gain by it
---@param self Buffing
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@return Unit?
function Buffing:choose(unit, friends, enemies)
	local ability = unit:getEnergy():getUsable("support", 1)
	if not ability or not self:_fighting(unit, enemies) then
		return
	end

	local best, bestLength = nil, math.huge
	for _, friend in ipairs(friends) do
		local open = friend:isAlive()
			and not self._boosts:has(friend, ability.id)
			and friend:getAttributes():gainsFrom(ability.boost)
		local length = open and self._navigator:walkingDistance(unit, friend, ability.range)
		if length and length < bestLength then
			best, bestLength = friend, length
		end
	end

	return best
end

--- Buffs them without stopping
---@param self Buffing
---@param unit Unit
---@param target Unit
---@return CombatEvent? event
function Buffing:perform(unit, target)
	local ability = unit:getEnergy():getUsable("support", 1)
	if not ability then
		return
	end
	unit:getEnergy():pay(ability, 1)
	self._boosts:apply(target, ability)
	Log.debug("Buff", { by = unit:getName(), target = target:getName(), ability = ability.name })

	return { kind = "buff", by = unit, target = target, ability = ability.name, amount = ability.strength, stat = ability.boost }
end

return Buffing
