--- How the player has set a unit up: what it does, and with which abilities. Plain data, so that it
--- is saved with the person.
---@class UnitSetup
---@field priorities ActionPriorities? Not in an older save, which starts with the usual ones
---@field attack AbilityId?
---@field block AbilityId? Only with a defensive ability
---@field heal AbilityId? Only with a healing ability
---@field explores boolean? Set once there is exploring to turn off. An older save lacks it.
---@field sneaks boolean? Set once there is sneaking to turn off. An older save lacks it.
---@field sneak AbilityId? Only with a sneak ability
---@field support AbilityId? Only with a support ability. In an older save, without `heal`, it is the healing one.
local UnitSetup = {}

--- In the order their abilities are applied
---@type AbilitySlot[]
local SLOTS = { "attack", "block", "heal", "support", "sneak" }

---@param unit Unit
---@param slot AbilitySlot
---@return AbilityId? id Of the ability in use for it, if any
local function inUse(unit, slot)
	local ability = unit:getLoadout():getActive(slot)
	return ability and ability.id
end

---@param unit Unit
---@return UnitSetup
function UnitSetup.of(unit)
	return {
		priorities = unit:getTactics():getAll(),
		explores = true,
		sneaks = true,
		attack = inUse(unit, "attack"),
		block = inUse(unit, "block"),
		heal = inUse(unit, "heal"),
		support = inUse(unit, "support"),
		sneak = inUse(unit, "sneak"),
	}
end

--- Sets the unit up as it was left before. An ability it can't use is ignored.
---@param unit Unit
---@param setup UnitSetup
function UnitSetup.apply(unit, setup)
	for _, slot in ipairs(SLOTS) do
		if setup[slot] then
			unit:getLoadout():choose(setup[slot])
		end
	end
	if setup.priorities then
		local usual, explore = unit:getTactics():get("support"), unit:getTactics():get("explore")
		unit:getTactics():setAll(setup.priorities)
		-- An older save, from before there was support to turn off, starts with the usual priority
		if not setup.heal then
			unit:getTactics():set("support", usual)
		end
		-- Likewise from before there was exploring
		if not setup.explores then
			unit:getTactics():set("explore", explore)
		end
		-- From before there was sneaking, it is off whatever the role
		if not setup.sneaks then
			unit:getTactics():set("sneak", nil)
		end
	end
end

return UnitSetup
