local class = require("core.class")
local Log = require("core.log")

--- Starting to sneak, which a unit does by itself while going about, with no enemy looking
---@class Sneaking
---@field _sneaks Sneaks
local Sneaking = class()

---@param sneaks Sneaks
---@return Sneaking
function Sneaking.new(sneaks)
	return setmetatable({ _sneaks = sneaks }, Sneaking) --[[@as Sneaking]]
end

--- Starts a unit on its way somewhere sneaking, if it has the means, can pay, is not sneaking
--- already, is on auto and is in no enemy's sight. It interrupts nothing.
---@param self Sneaking
---@param unit Unit
function Sneaking:start(unit)
	if not unit:isAuto() or not unit:getPath()[1] or unit:getAttributes():isSneaking() or unit:getCover():isWatched() then
		return
	end

	local ability = unit:getEnergy():getReady("sneak")
	if ability then
		unit:getEnergy():use(ability)
		self._sneaks:apply(unit, ability)
		Log.debug("Sneaking", { unit = unit:getName(), ability = ability.name })
	end
end

return Sneaking
