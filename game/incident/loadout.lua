local class = require("core.class")
local config = require("game.config.people")

--- What an ability is used for
---@alias AbilitySlot "attack"|"block"|"heal"|"support"|"sneak"

--- A unit's abilities, and which one it uses for each job
---@class Loadout
---@field _abilities CharacterAbility[]
---@field _active table<AbilitySlot, CharacterAbility>
local Loadout = class()

---@type table<AbilityKind, AbilitySlot>
local SLOTS = { offensive = "attack", defensive = "block", healing = "heal", support = "support", buff = "support", sneak = "sneak" }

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

--- Starts with the strongest of each kind in use, apart from any attack or support given. Support is
--- a taunt, or a buff for one with no taunt.
---@param abilities CharacterAbility[] Including an offensive one
---@param attack AbilityId?
---@param support AbilityId?
---@return Loadout
function Loadout.new(abilities, attack, support)
	local active = {
		attack = assert(Loadout.strongest(abilities, "offensive"), "nothing to attack with"),
		block = Loadout.strongest(abilities, "defensive"),
		heal = Loadout.strongest(abilities, "healing"),
		support = Loadout.strongest(abilities, "support") or Loadout.strongest(abilities, "buff"),
		sneak = Loadout.strongest(abilities, "sneak"),
	}
	local self = setmetatable({ _abilities = abilities, _active = active }, Loadout) --[[@as Loadout]]
	if attack then
		self:choose(attack)
	end
	if support then
		self:choose(support)
	end

	return self
end

---@param self Loadout
---@return CharacterAbility[]
function Loadout:getAll()
	return self._abilities
end

---@param self Loadout
---@param slot AbilitySlot
---@return CharacterAbility? ability Nil if it has none, which there always is for attack
function Loadout:getActive(slot)
	return self._active[slot]
end

--- The ability an action would use
---@param self Loadout
---@param action ActionId
---@return CharacterAbility? ability Nil if the action is not open to it, or uses none
function Loadout:getAbility(action)
	if action == "revive" or action == "heal" then
		return self._active.heal
	end
	return self._active[action]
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

return Loadout
