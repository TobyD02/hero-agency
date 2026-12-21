local class = require("core.class")

--- Plays the sounds of an incident, by noticing what has changed since it last looked
---@class IncidentSounds
---@field _incident Incident
---@field _audio Audio
---@field _health table<Unit, number>
---@field _saved table<Civilian, boolean>
---@field _decided boolean
local IncidentSounds = class()

---@param incident Incident
---@param audio Audio
---@return IncidentSounds
function IncidentSounds.new(incident, audio)
	local health = {}
	for _, units in ipairs({ incident:getHeroes(), incident:getVillains() }) do
		for _, unit in ipairs(units) do
			health[unit] = unit:getHealth()
		end
	end

	local self = { _incident = incident, _audio = audio, _health = health, _saved = {}, _decided = false }
	return setmetatable(self, IncidentSounds) --[[@as IncidentSounds]]
end

---@param self IncidentSounds
function IncidentSounds:update()
	for unit, before in pairs(self._health) do
		local health = unit:getHealth()
		if health < before then
			self._audio:play(unit:isAlive() and "hit" or "down")
		elseif health > before then
			self._audio:play("heal")
		end
		self._health[unit] = health
	end

	for _, civilian in ipairs(self._incident:getCivilians()) do
		if civilian:isSaved() and not self._saved[civilian] then
			self._saved[civilian] = true
			self._audio:play("saved")
		end
	end

	local outcome = self._incident:getOutcome()
	if outcome and not self._decided then
		self._decided = true
		self._audio:play(outcome == "won" and "win" or "lose")
	end
end

return IncidentSounds
