local Log = require("core.log")

--- One unit's attack on another
local Attack = {}

--- Attacks the target with the ability in use for fighting, if enough time has passed since the last
--- attack and there is the Focus for it. The target may avoid it, and pays for a block. Reach is
--- not checked.
---@param unit Unit
---@param target Unit
---@param random fun(): number From 0 up to 1, as math.random gives
---@return CombatEvent? event Nil if it did not attack
function Attack.make(unit, target, random)
	if not unit:isReady() then
		return
	end

	local ability = unit:getLoadout():getFighting()
	if not unit:getFocus():spend(ability.cost) then
		return
	end

	local before = target:getHealth()
	local avoided = random() < target:getAvoidChance()
	local kind = "hit"
	if avoided then
		kind = "miss"
		if target:canBlock() then
			kind = "blocked"
			target:getFocus():spend(target:getLoadout():getFighting().cost)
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
