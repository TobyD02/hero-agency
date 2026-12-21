local Log = require("core.log")

--- One unit's attack on another
local Attack = {}

--- Attacks the target if enough time has passed since the last attack, with the ability in use for
--- fighting. The target may avoid it. Reach is not checked.
---@param unit Unit
---@param target Unit
---@param random fun(): number From 0 up to 1, as math.random gives
---@return CombatEvent? event Nil if it is too soon to attack
function Attack.make(unit, target, random)
	if not unit:isReady() then
		return
	end

	local ability = unit:getLoadout():getFighting()
	local before = target:getHealth()
	local avoided = random() < target:getAvoidChance()
	local kind = "hit"
	if avoided then
		kind = target:isGuarding() and "blocked" or "miss"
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
