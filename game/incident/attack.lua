local Log = require("core.log")

--- Something one unit did to another, for showing the player
---@class CombatEvent
---@field kind "hit"|"miss"|"blocked"|"heal"|"revive"|"taunt"|"buff"
---@field by Unit
---@field target Unit
---@field targets Unit[]? Everyone it was done to, for a taunt
---@field ability string The name of the ability used
---@field amount number Health taken off or restored, or the points a buff adds
---@field stat StatName? The one a buff raises

--- One unit's attack on another
local Attack = {}

--- Attacks the target with the ability in use for attacking, or one that takes Stamina once Focus has
--- run out, if enough time has passed since the last attack and there is enough to pay for it. The target may avoid it, and pays for a block. Reach is
--- not checked.
---@param unit Unit
---@param target Unit
---@param random fun(): number From 0 up to 1, as math.random gives
---@return CombatEvent? event Nil if it did not attack
function Attack.make(unit, target, random)
	if not unit:isReady() then
		return
	end

	local ability = unit:getEnergy():getUsable("attack", 1)
	if not ability then
		return
	end
	unit:getEnergy():pay(ability, 1)

	local before = target:getHealth()
	local avoided = random() < target:getAvoidChance()
	local kind = "hit"
	if avoided then
		kind = "miss"
		local block = target:getBlock()
		if block then
			kind = "blocked"
			target:getEnergy():pay(block, 1)
		end
	else
		target:takeDamage(ability.strength)
	end
	local data = { by = unit:getName(), target = target:getName(), targetHealth = target:getHealth() }
	Log.debug(avoided and "Attack avoided" or "Attack", data)
	unit:startCooldown()

	local amount = before - target:getHealth()
	return { kind = kind, by = unit, target = target, ability = ability.name, amount = amount }
end

return Attack
