--- How the player has set a unit up: what it does, and with which abilities. Plain data, so that it
--- is saved with the person.
---@class UnitSetup
---@field priorities ActionPriorities? Not in an older save, which starts with the usual ones
---@field attack AbilityId?
---@field block AbilityId? Only with a defensive ability
---@field heal AbilityId? Only with a healing ability. An older save calls it `support`.

local UnitSetup = {}

--- In the order their abilities are applied
---@type AbilitySlot[]
local SLOTS = { "attack", "block", "heal" }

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
		attack = inUse(unit, "attack"),
		block = inUse(unit, "block"),
		heal = inUse(unit, "heal"),
	}
end

--- Sets the unit up as it was left before. An ability it can't use is ignored.
---@param unit Unit
---@param setup UnitSetup
function UnitSetup.apply(unit, setup)
	-- An older save's name for the healing ability, which choosing by ID finds all the same
	local older = setup --[[@as table]]
	if not setup.heal and older.support then
		unit:getLoadout():choose(older.support)
	end
	for _, slot in ipairs(SLOTS) do
		if setup[slot] then
			unit:getLoadout():choose(setup[slot])
		end
	end
	if setup.priorities then
		unit:getTactics():setAll(setup.priorities)
	end
end

return UnitSetup
