local class = require("core.class")
local config = require("game.config.incident")
local Log = require("core.log")

--- How an incident is decided: the outcome, a rescue's time limit, and what has happened
---@class Objective
---@field _heroes Unit[]
---@field _villains Unit[]
---@field _civilians Civilian[]
---@field _timeLeft number? Seconds left, in a rescue
---@field _decided boolean Whether the outcome has been logged
local Objective = class()

---@param units Unit[]
---@return boolean
local function anyAlive(units)
	for _, unit in ipairs(units) do
		if unit:isAlive() then
			return true
		end
	end

	return false
end

---@param heroes Unit[]
---@param villains Unit[]
---@param civilians Civilian[]
---@param timeLimit number? Seconds, for a rescue
---@return Objective
function Objective.new(heroes, villains, civilians, timeLimit)
	local self = {
		_heroes = heroes,
		_villains = villains,
		_civilians = civilians,
		_timeLeft = timeLimit,
		_decided = false,
	}
	return setmetatable(self, Objective) --[[@as Objective]]
end

--- Counts down a rescue's time limit
---@param self Objective
---@param dt number
---@return boolean goesOn False once a rescue is decided or out of time, when nothing more happens
function Objective:passTime(dt)
	if not self._timeLeft then
		return true
	end

	-- Nobody is saved after time is up
	if self:getOutcome() then
		return false
	end

	self._timeLeft = math.max(0, self._timeLeft - dt)
	return self._timeLeft > 0
end

--- Seconds left in a rescue, nil for other incidents
---@param self Objective
---@return number?
function Objective:getTimeLeft()
	return self._timeLeft
end

---@param self Objective
---@return integer
function Objective:_countSaved()
	local saved = 0
	for _, civilian in ipairs(self._civilians) do
		if civilian:isSaved() then
			saved = saved + 1
		end
	end

	return saved
end

--- How many were saved in a decided rescue. There is nothing for other incidents, or once the
--- squad is down.
---@param self Objective
---@return integer? saved
---@return integer? total
function Objective:getRescueResult()
	if not self._timeLeft or not self:getOutcome() or not anyAlive(self._heroes) then
		return
	end

	return self:_countSaved(), #self._civilians
end

--- Whether a civilian is still to be saved
---@param self Objective
---@return boolean
function Objective:hasCivilianWaiting()
	return self:_countSaved() < #self._civilians
end

--- What has happened so far, for scoring
---@param self Objective
---@return IncidentEvent[]
function Objective:getEvents()
	---@type IncidentEvent[]
	local events = {}

	for _, villain in ipairs(self._villains) do
		if not villain:isAlive() then
			table.insert(events, { type = "villain_defeated" })
		end
	end
	for _ = 1, self:_countSaved() do
		table.insert(events, { type = "civilian_saved" })
	end

	local saved, total = self:getRescueResult()
	if saved and total then
		table.insert(events, { type = "rescue_finished", saved = saved, total = total })
	end

	return events
end

--- Lost once every hero is down. A rescue is otherwise decided when everyone is saved or time runs
--- out, by the share saved; any other incident is won once every villain is down.
---@param self Objective
---@return IncidentOutcome? outcome Nil while undecided
function Objective:getOutcome()
	if not anyAlive(self._heroes) then
		return "lost"
	end

	if self._timeLeft then
		local saved = self:_countSaved()
		if saved < #self._civilians and self._timeLeft > 0 then
			return
		end

		return saved / #self._civilians >= config.rescuePassShare and "won" or "lost"
	end

	if not anyAlive(self._villains) then
		return "won"
	end
end

--- Logs the outcome the first time there is one
---@param self Objective
function Objective:logOutcome()
	local outcome = not self._decided and self:getOutcome()
	if not outcome then
		return
	end

	self._decided = true
	local saved, total = self:getRescueResult()
	Log.info("Incident decided", { outcome = outcome, saved = saved, total = total })
end

return Objective
