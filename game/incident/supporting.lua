local class = require("core.class")

--- The support action, which does what the kind of ability in use for it does
---@class Supporting : Action
---@field _byKind table<AbilityKind, Action>
local Supporting = class()

---@param byKind table<AbilityKind, Action>
---@return Supporting
function Supporting.new(byKind)
	return setmetatable({ _byKind = byKind }, Supporting) --[[@as Supporting]]
end

---@param self Supporting
---@param unit Unit
---@return Action?
function Supporting:_actionFor(unit)
	local ability = unit:getEnergy():getUsable("support", 1)
	return ability and self._byKind[ability.kind]
end

---@param self Supporting
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@param inPassing boolean?
---@return any
function Supporting:choose(unit, friends, enemies, inPassing)
	local action = self:_actionFor(unit)
	return action and action:choose(unit, friends, enemies, inPassing)
end

---@param self Supporting
---@param unit Unit
---@param target any
---@param friends Unit[]
---@param enemies Unit[]
---@param dt number
---@return CombatEvent? event
function Supporting:perform(unit, target, friends, enemies, dt)
	local action = self:_actionFor(unit)
	if action then
		return (action:perform(unit, target, friends, enemies, dt))
	end
end

return Supporting
