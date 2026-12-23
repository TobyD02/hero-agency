local class = require("core.class")
local Log = require("core.log")

--- The sneak action: starting to sneak, which can only be done with no enemy looking
---@class Sneaking : Action
---@field _sneaks Sneaks
local Sneaking = class()

---@param sneaks Sneaks
---@return Sneaking
function Sneaking.new(sneaks)
	return setmetatable({ _sneaks = sneaks }, Sneaking) --[[@as Sneaking]]
end

--- Itself, while it is neither sneaking nor in an enemy's sight and can pay
---@param _self Sneaking
---@param unit Unit
---@return Unit?
function Sneaking.choose(_self, unit)
	local open = unit:getEnergy():getReady("sneak")
		and not unit:getAttributes():isSneaking()
		and not unit:getCover():isWatched()
	return open and unit or nil
end

--- Starts without stopping
---@param self Sneaking
---@param unit Unit
function Sneaking:perform(unit)
	local ability = unit:getEnergy():getReady("sneak")
	if ability then
		unit:getEnergy():use(ability)
		self._sneaks:apply(unit, ability)
		Log.debug("Sneaking", { unit = unit:getName(), ability = ability.name })
	end
end

return Sneaking
