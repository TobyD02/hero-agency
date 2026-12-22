local class = require("core.class")
local ResourcePool = require("game.incident.resource_pool")

--- A unit's Stamina and Focus, and which of its abilities they can pay for. Stamina comes back
--- during an incident and Focus does not.
---@class Energy
---@field _loadout Loadout
---@field _attributes Attributes
---@field _pools table<AbilityResource, ResourcePool>
local Energy = class()

---@param character Character
---@param loadout Loadout
---@param attributes Attributes
---@return Energy
function Energy.new(character, loadout, attributes)
	local self = setmetatable({
		_loadout = loadout,
		_attributes = attributes,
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
---@param times number Uses, or seconds of healing
---@return boolean
function Energy:_canPay(ability, times)
	return self._pools[ability.resource]:has(ability.cost * times)
end

--- The ability that would be used for a job: the one in use, or, once there is too little Focus for
--- it, the strongest of its kind that takes Stamina
---@param self Energy
---@param slot AbilitySlot
---@param times number Uses, or seconds of healing
---@return CharacterAbility? ability Nil if neither can be paid for
function Energy:getUsable(slot, times)
	local ability = self._loadout:getActive(slot)
	if ability and ability.resource == "focus" and not self:_canPay(ability, times) then
		ability = self._loadout:getStaminaAbility(ability.kind)
	end

	if ability and self:_canPay(ability, times) then
		return self._attributes:boost(ability)
	end
end

--- Spends what an ability from getUsable costs
---@param self Energy
---@param ability CharacterAbility
---@param times number
function Energy:pay(ability, times)
	self._pools[ability.resource]:spend(ability.cost * times)
end

---@param self Energy
---@param dt number
function Energy:recover(dt)
	for _, pool in pairs(self._pools) do
		pool:recover(dt)
	end
end

return Energy
