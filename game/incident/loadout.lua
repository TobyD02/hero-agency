local class = require("core.class")
local config = require("game.config.people")

--- What an ability is used for. Offensive and defensive abilities are both for fighting.
---@alias AbilitySlot "fight"|"support"

--- A unit's abilities, and which one it uses for each job
---@class Loadout
---@field _abilities CharacterAbility[]
---@field _active table<AbilitySlot, CharacterAbility>
local Loadout = class()

---@type table<AbilityKind, AbilitySlot>
local SLOTS = { offensive = "fight", defensive = "fight", support = "support" }

--- The first of the strongest of a kind
---@param abilities CharacterAbility[]
---@param kind AbilityKind
---@return CharacterAbility?
function Loadout.strongest(abilities, kind)
	local best
	for _, ability in ipairs(abilities) do
		if ability.kind == kind and (not best or ability.strength > best.strength) then
			best = ability
		end
	end

	return best
end

--- The strongest of a kind that takes Stamina, to use once Focus has run out
---@param self Loadout
---@param kind AbilityKind
---@return CharacterAbility?
function Loadout:getStaminaAbility(kind)
	local physical = {}
	for _, ability in ipairs(self._abilities) do
		if ability.resource == "stamina" then
			table.insert(physical, ability)
		end
	end

	return Loadout.strongest(physical, kind)
end

--- The chance of avoiding a hit while a defensive ability is in use
---@param avoidChance number
---@param ability CharacterAbility
---@return number
function Loadout.guardedChance(avoidChance, ability)
	return math.min(config.mostGuardedAvoid, avoidChance * ability.strength)
end

--- Starts with the strongest attack and the strongest support in use
---@param abilities CharacterAbility[] Including an offensive one
---@return Loadout
function Loadout.new(abilities)
	local active = {
		fight = assert(Loadout.strongest(abilities, "offensive"), "nothing to attack with"),
		support = Loadout.strongest(abilities, "support"),
	}
	return setmetatable({ _abilities = abilities, _active = active }, Loadout) --[[@as Loadout]]
end

---@param self Loadout
---@return CharacterAbility[]
function Loadout:getAll()
	return self._abilities
end

--- The ability in use for fighting, which there always is
---@param self Loadout
---@return CharacterAbility
function Loadout:getFighting()
	return self._active.fight --[[@as CharacterAbility]]
end

---@param self Loadout
---@param slot AbilitySlot
---@return CharacterAbility? ability Nil only for support, if it has none
function Loadout:getActive(slot)
	return self._active[slot]
end

--- The ability an action would use. Fighting is with one ability at a time, so only one of attack
--- and block has one.
---@param self Loadout
---@param action ActionId
---@return CharacterAbility? ability Nil if the action is not open to it, or uses none
function Loadout:getAbility(action)
	local fighting = self:getFighting()
	if action == "attack" then
		return fighting.kind == "offensive" and fighting or nil
	elseif action == "block" then
		return fighting.kind == "defensive" and fighting or nil
	elseif action == "revive" or action == "heal" then
		return self._active.support
	end
end

--- Makes an ability the one in use for its job. One it does not have is ignored.
---@param self Loadout
---@param id AbilityId
---@return boolean changed
function Loadout:choose(id)
	for _, ability in ipairs(self._abilities) do
		local slot = SLOTS[ability.kind]
		if ability.id == id and self._active[slot] ~= ability then
			self._active[slot] = ability
			return true
		end
	end

	return false
end

--- Puts the strongest attack in use, if fighting with something that is not one
---@param self Loadout
function Loadout:chooseAttack()
	if self._active.fight.kind ~= "offensive" then
		self._active.fight = assert(Loadout.strongest(self._abilities, "offensive"))
	end
end

return Loadout
