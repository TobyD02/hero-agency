local class = require("core.class")
local Cooldowns = require("game.incident.cooldowns")
local ResourcePool = require("game.incident.resource_pool")

--- A unit's Stamina and Focus, and which of its abilities it can use: those they can pay for which
--- have cooled down. Stamina comes back during an incident and Focus does not.
---@class Energy
---@field _loadout Loadout
---@field _attributes Attributes
---@field _pools table<AbilityResource, ResourcePool>
---@field _cooldowns Cooldowns
local Energy = class()

---@param character Character
---@param loadout Loadout
---@param attributes Attributes
---@return Energy
function Energy.new(character, loadout, attributes)
	local self = setmetatable({
		_loadout = loadout,
		_attributes = attributes,
		_cooldowns = Cooldowns.new(),
		_pools = {
			stamina = ResourcePool.new(character.stamina, character.staminaRecovery),
			focus = ResourcePool.new(character.focus, 0),
		},
	}, Energy)
	return self --[[@as Energy]]
end

---@param self Energy
---@param resource AbilityResource
---@return ResourcePool
function Energy:getPool(resource)
	return self._pools[resource]
end

---@param self Energy
---@param ability CharacterAbility
---@return boolean
function Energy:_canPay(ability)
	return self._pools[ability.resource]:has(ability.cost)
end

--- The ability that would be used for a job: the one in use, or, once there is too little Focus for
--- it, the strongest of its kind that takes Stamina
---@param self Energy
---@param slot AbilitySlot
---@return CharacterAbility? ability Nil if neither can be paid for
function Energy:getUsable(slot)
	local ability = self._loadout:getActive(slot)
	if ability and ability.resource == "focus" and not self:_canPay(ability) then
		ability = self._loadout:getStaminaAbility(ability.kind)
	end

	if ability and self:_canPay(ability) then
		return self._attributes:boost(ability)
	end
end

--- The ability it could use for a job this moment: one from getUsable which has cooled down
---@param self Energy
---@param slot AbilitySlot
---@return CharacterAbility?
function Energy:getReady(slot)
	local ability = self:getUsable(slot)
	if ability and self._cooldowns:isReady(ability.id) then
		return ability
	end
end

--- Whether the ability for a job has cooled down, whether or not it can be paid for
---@param self Energy
---@param slot AbilitySlot
---@return boolean
function Energy:isCooled(slot)
	local ability = self:getUsable(slot) or self._loadout:getActive(slot)
	return not ability or self._cooldowns:isReady(ability.id)
end

--- Pays for an ability from getReady and starts its cooldown
---@param self Energy
---@param ability CharacterAbility
function Energy:use(ability)
	self._pools[ability.resource]:spend(ability.cost)
	self._cooldowns:start(ability)
end

---@param self Energy
---@return Cooldowns
function Energy:getCooldowns()
	return self._cooldowns
end

---@param self Energy
---@param dt number
function Energy:cool(dt)
	self._cooldowns:update(dt)
end

---@param self Energy
---@param dt number
function Energy:recover(dt)
	for _, pool in pairs(self._pools) do
		pool:recover(dt)
	end
end

return Energy
