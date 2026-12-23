local class = require("core.class")

--- The treat action, only ever under an order: first aid for the friend it names if they are down,
--- and then healing until they are well
---@class Treating : Action
---@field _healing Healing Does the treating
local Treating = class()

---@param healing Healing
---@return Treating
function Treating.new(healing)
	return setmetatable({ _healing = healing }, Treating) --[[@as Treating]]
end

---@param self Treating
---@param unit Unit
---@param _friends Unit[]
---@param _enemies Unit[]
---@param inPassing boolean? An order to treat is never carried out on the way to something else
---@return Unit?
function Treating:choose(unit, _friends, _enemies, inPassing)
	local order = unit:getInstructions():getCurrent()
	if not inPassing and order then
		return order.friend
	end
end

---@param self Treating
---@param unit Unit
---@param friend Unit
---@param friends Unit[]
---@param enemies Unit[]
---@return CombatEvent? event
---@return Unit? blocker
function Treating:perform(unit, friend, friends, enemies)
	return self._healing:perform(unit, friend, friends, enemies)
end

return Treating
