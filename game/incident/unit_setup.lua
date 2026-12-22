--- How the player has set a unit up: what it does, and with which abilities. Plain data, so that it
--- is saved with the person.
---@class UnitSetup
---@field priorities ActionPriorities? Not in an older save, which starts with the usual ones
---@field attack AbilityId?
---@field block AbilityId? Only with a defensive ability
---@field support AbilityId? Only with a support ability

local UnitSetup = {}

--- In the order their abilities are applied
---@type AbilitySlot[]
local SLOTS = { "attack", "block", "support" }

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
		support = inUse(unit, "support"),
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
		unit:getTactics():setAll(setup.priorities)
	end
end

return UnitSetup
