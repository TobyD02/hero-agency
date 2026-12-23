local class = require("core.class")
local config = require("game.config.incident")
local Log = require("core.log")

---@class ThreatEntry
---@field by Unit Whoever attacked them last
---@field left number Seconds until they are no longer under attack
---@field response "flee"|"fight"? What they are doing about it, for showing the player
---@field over boolean Whether they have nowhere better to flee to, until attacked again

--- Who is under attack, by whom and for how much longer
---@class Threats
---@field _entries table<Unit, ThreatEntry>
local Threats = class()

---@return Threats
function Threats.new()
	return setmetatable({ _entries = {} }, Threats) --[[@as Threats]]
end

--- Notes an attack on a unit, whether or not it hurt them
---@param self Threats
---@param target Unit
---@param by Unit
function Threats:strike(target, by)
	local entry = self._entries[target] or {}
	entry.by, entry.left, entry.over = by, config.underAttackTime, false
	self._entries[target] = entry
end

--- Who attacked a unit last, while it is under attack. They may have gone down since.
---@param self Threats
---@param unit Unit
---@return Unit? by
function Threats:getAttacker(unit)
	local entry = self._entries[unit]
	return entry and entry.by
end

--- Whether it has stopped fleeing for want of anywhere better, and has not been attacked since
---@param self Threats
---@param unit Unit
---@return boolean
function Threats:isFleeingOver(unit)
	local entry = self._entries[unit]
	return entry ~= nil and entry.over
end

---@param self Threats
---@param unit Unit
function Threats:endFleeing(unit)
	local entry = self._entries[unit]
	if entry then
		entry.over = true
	end
end

--- Notes what a unit under attack is doing about it, logging what it starts
---@param self Threats
---@param unit Unit
---@param response "flee"|"fight"? Nil if it carries on as it was
function Threats:respond(unit, response)
	local entry = self._entries[unit]
	if not entry or entry.response == response then
		return
	end

	entry.response = response
	if response then
		local message = response == "flee" and "Fleeing" or "Fighting back"
		Log.debug(message, { unit = unit:getName(), attacker = entry.by:getName() })
	end
end

---@param self Threats
---@param unit Unit
---@return "flee"|"fight"?
function Threats:getResponse(unit)
	local entry = self._entries[unit]
	return entry and entry.response
end

---@param self Threats
---@param dt number
function Threats:update(dt)
	for unit, entry in pairs(self._entries) do
		entry.left = entry.left - dt
		if entry.left <= 0 or not unit:isAlive() then
			self._entries[unit] = nil
		end
	end
end

return Threats
