--- How the player has set a unit up: what it does, and with which abilities. Plain data, so that it
--- is saved with the person.
---@class UnitSetup
---@field priority UnitPriority
---@field fight AbilityId
---@field support AbilityId? Only with a support ability

local UnitSetup = {}

---@param unit Unit
---@return UnitSetup
function UnitSetup.of(unit)
	local loadout = unit:getLoadout()
	local support = loadout:getActive("support")
	return {
		priority = unit:getPriority(),
		fight = loadout:getFighting().id,
		support = support and support.id,
	}
end

--- Sets the unit up as it was left before. An ability or priority it can't use is ignored.
---@param unit Unit
---@param setup UnitSetup
function UnitSetup.apply(unit, setup)
	local loadout = unit:getLoadout()
	loadout:choose(setup.fight)
	if setup.support then
		loadout:choose(setup.support)
	end
	unit:setPriority(setup.priority)
end

return UnitSetup
