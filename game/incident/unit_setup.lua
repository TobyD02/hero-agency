local Roles = require("game.people.roles")

--- How the player has set a unit up: what it does, and with which abilities. Plain data, so that it
--- is saved with the person.
---@class UnitSetup
---@field priorities ActionPriorities? Not in an older save, which starts with the usual ones
---@field attack AbilityId?
---@field block AbilityId? Only with a defensive ability
---@field heal AbilityId? Only with a healing ability
---@field explores boolean? Set once there is exploring to turn off. An older save lacks it.
---@field revised boolean? Set once saved with the present usual priorities. An older save lacks it.
---@field reaction Reaction? Not in an older save, which starts with the role's
---@field sneak AbilityId? Only with a sneak ability
---@field support AbilityId? Only with a support ability. In an older save, without `heal`, it is the healing one.
---@field group integer? Which group they were last in, written by `Groups`. An older save lacks it, and means 1.
---@field leads boolean? Whether they were its chosen leader, written by `Groups`
local UnitSetup = {}

--- The actions whose usual priorities have changed
---@type ActionId[]
local REVISED = { "revive", "heal", "block", "attack", "save" }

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

--- Gives a unit left at its role's former priorities the present ones. Any the player changed are
--- left as they are.
---@param unit Unit
local function revise(unit)
	local role = Roles.get(unit:getAttributes():getCharacter().role)
	local tactics, former = unit:getTactics(), role.former
	if not former then
		return
	end
	for _, action in ipairs(REVISED) do
		if tactics:get(action) ~= former[action] then
			return
		end
	end

	for _, action in ipairs(REVISED) do
		tactics:set(action, role.priorities[action])
	end
	-- A buff stays level with what it was level with
	if role.formerBuffs and tactics:get("support") == role.formerBuffs then
		tactics:set("support", role.buffs)
	end
end

---@param unit Unit
---@return UnitSetup
function UnitSetup.of(unit)
	return {
		priorities = unit:getTactics():getAll(),
		explores = true,
		revised = true,
		reaction = unit:getTactics():getReaction(),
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
	if setup.reaction then
		unit:getTactics():setReaction(setup.reaction)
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
		if not setup.revised then
			revise(unit)
		end
	end
end

return UnitSetup
