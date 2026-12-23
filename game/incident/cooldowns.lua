local class = require("core.class")

---@class RunningCooldown
---@field left number Seconds
---@field length number Seconds

--- Which of a unit's abilities have just been used, and how long until each can be again
---@class Cooldowns
---@field _running table<AbilityId, RunningCooldown>
local Cooldowns = class()

---@return Cooldowns
function Cooldowns.new()
	return setmetatable({ _running = {} }, Cooldowns) --[[@as Cooldowns]]
end

---@param self Cooldowns
---@param ability CharacterAbility
function Cooldowns:start(ability)
	self._running[ability.id] = { left = ability.cooldown, length = ability.cooldown }
end

---@param self Cooldowns
---@param id AbilityId
---@return boolean
function Cooldowns:isReady(id)
	return self._running[id] == nil
end

--- How much of an ability's cooldown is still to run, from 1 just after a use down to 0
---@param self Cooldowns
---@param id AbilityId
---@return number
function Cooldowns:getShare(id)
	local running = self._running[id]
	return running and running.left / running.length or 0
end

---@param self Cooldowns
---@param dt number
function Cooldowns:update(dt)
	for id, running in pairs(self._running) do
		running.left = running.left - dt
		if running.left <= 0 then
			self._running[id] = nil
		end
	end
end

return Cooldowns
