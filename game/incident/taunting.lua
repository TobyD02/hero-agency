local class = require("core.class")
local Log = require("core.log")

--- The support action with a taunt in use: making the enemies within reach go for the unit.
--- Those already taunted are left alone, so it is used again only as taunts wear off.
---@class Taunting : Action
---@field _navigator Navigator
---@field _visibility Visibility
---@field _taunts Taunts
local Taunting = class()

---@param navigator Navigator
---@param visibility Visibility
---@param taunts Taunts
---@return Taunting
function Taunting.new(navigator, visibility, taunts)
	local self = { _navigator = navigator, _visibility = visibility, _taunts = taunts }
	return setmetatable(self, Taunting) --[[@as Taunting]]
end

--- The enemies it would taunt from where it is, if it can this moment. One who cannot see it would
--- forget the taunt at once, so is left alone.
---@param self Taunting
---@param unit Unit
---@param _friends Unit[]
---@param enemies Unit[]
---@return Unit[]?
function Taunting:choose(unit, _friends, enemies)
	local ability = unit:getEnergy():getReady("support")
	if not ability then
		return
	end

	local found = {}
	for _, enemy in ipairs(enemies) do
		local open = enemy:isAlive()
			and not self._taunts:getTaunter(enemy)
			and self._visibility:canSee(enemy, unit)
		if open and self._navigator:walkingDistance(unit, enemy, ability.range) then
			table.insert(found, enemy)
		end
	end

	return found[1] and found
end

--- Taunts them all at the cost of one use, without stopping
---@param self Taunting
---@param unit Unit
---@param targets Unit[]
---@return CombatEvent? event
function Taunting:perform(unit, targets)
	local ability = unit:getEnergy():getReady("support")
	if not ability then
		return
	end
	unit:getEnergy():use(ability)

	for _, target in ipairs(targets) do
		self._taunts:apply(target, unit, ability.strength)
		Log.debug("Taunt", { by = unit:getName(), target = target:getName() })
	end

	return { kind = "taunt", by = unit, target = targets[1], targets = targets, ability = ability.name, amount = 0 }
end

return Taunting
