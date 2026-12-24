local class = require("core.class")
local Log = require("core.log")
local Random = require("core.random")
local SimClock = require("core.time.sim_clock")
local Schedule = require("core.time.schedule")
local CallGenerator = require("game.agency.call_generator")
local AreaMove = require("game.agency.area_move")
local eventKinds = require("game.agency.event_kinds")

--- What is saved of the agency: plain data
---@class AgencyData
---@field time number Minutes since the start
---@field randomState integer
---@field calls table<integer, Call> The open ones
---@field schedule ScheduleData
---@field mapSize integer? The size of the map the calls are on. Older saves have none.

--- What the agency needs of the world around it
---@class AgencyHooks : CallWorld
---@field takeId fun(): integer Gives the next ID, which the campaign shares among everything
---@field callIgnored fun(call: Call) A call ran out unanswered
---@field addNewcomer fun(): Person? Someone new is for hire, unless there are enough
---@field payWages fun(): integer Pays the team, and says how much it came to
---@field mostCalls fun(): integer How many calls can be open at once
---@field finishJob fun(which: JobKey): Job? Finishes one of the headquarters' jobs, if it is under way

--- The agency's time, and what happens in it: the clock, what is scheduled and the open calls.
--- It draws nothing. It works on the data it is given, which is always what to save.
---@class Agency
---@field _data AgencyData
---@field _config table
---@field _clock SimClock
---@field _schedule Schedule
---@field _random Random
---@field _generator CallGenerator
---@field _hooks AgencyHooks
---@field _notice AgencyNotice? The last thing to happen, until the player moves on
local Agency = class()

---@param seed integer
---@return AgencyData
function Agency.newData(seed)
	return {
		time = 0,
		randomState = Random.new(seed):getState(),
		calls = {},
		schedule = Schedule.emptyData(),
		mapSize = 1,
	}
end

--- Why saved data can't be played, or nil if it can
---@param data any
---@return string?
function Agency.problemWith(data)
	if type(data) ~= "table" then
		return "the save has no agency"
	end
	if type(data.time) ~= "number" or type(data.randomState) ~= "number" then
		return "the agency has no time or random state"
	end
	if type(data.calls) ~= "table" or type(data.schedule) ~= "table" then
		return "the agency has no calls or schedule"
	end
	if type(data.schedule.entries) ~= "table" or type(data.schedule.nextSeq) ~= "number" then
		return "the schedule is damaged"
	end
end

---@param data AgencyData
---@param config table `game/config/agency.lua`
---@param hooks AgencyHooks
---@return Agency
function Agency.new(data, config, hooks)
	local random = Random.new(data.randomState)
	local self = setmetatable({
		_data = data,
		_config = config,
		_clock = SimClock.new(data.time, config.minutesPerSecond),
		_schedule = Schedule.new(data.schedule),
		_random = random,
		_generator = CallGenerator.new(config, random:asFunction(), hooks),
		_hooks = hooks,
	}, Agency) --[[@as Agency]]

	-- Calls saved before they could be answered can't be. Their expiry then finds nothing.
	for id, call in pairs(data.calls) do
		if not (call.kind and call.seed) then
			data.calls[id] = nil
		end
	end

	if not self._schedule:has("call_arrives") then
		self:scheduleNextCall()
	end
	if not self._schedule:has("newcomer_arrives") then
		self:scheduleNewcomer()
	end
	if not self._schedule:has("wages_due") then
		self:scheduleWages()
	end
	return self
end

---@param self Agency
---@return number minutes
function Agency:getTime()
	return self._clock:getTime()
end

--- Speeds are 0 (paused) or one of the config's
---@param self Agency
---@param speed number
function Agency:setSpeed(speed)
	self._clock:setSpeed(speed)
	self._notice = nil
	Log.debug("Clock speed", { speed = speed })
end

---@param self Agency
---@return number
function Agency:getSpeed()
	return self._clock:getSpeed()
end

--- The last event worth telling the player of, which stays until they set a speed
---@param self Agency
---@return AgencyNotice?
function Agency:getNotice()
	return self._notice
end

--- The open calls, oldest first
---@param self Agency
---@return Call[]
function Agency:getCalls()
	local calls = {}
	for _, call in pairs(self._data.calls) do
		table.insert(calls, call)
	end
	table.sort(calls, function(a, b)
		return a.id < b.id
	end)

	return calls
end

---@param self Agency
---@param id integer
---@return Call?
function Agency:getCall(id)
	return self._data.calls[id]
end

--- Schedules the next call to come in, after the usual wait
---@param self Agency
function Agency:scheduleNextCall()
	self._schedule:add(self._clock:getTime() + self._generator:nextInterval(), "call_arrives")
	self:_keepRandomState()
end

--- Schedules the next person to become known, after a wait
---@param self Agency
function Agency:scheduleNewcomer()
	local wait = self._random:integer(self._config.newcomerIntervalMin, self._config.newcomerIntervalMax)
	self._schedule:add(self._clock:getTime() + wait, "newcomer_arrives")
	self:_keepRandomState()
end

--- Someone new is for hire, and the next is scheduled
---@param self Agency
---@return Person?
function Agency:welcomeNewcomer()
	local person = self._hooks.addNewcomer()
	self:scheduleNewcomer()
	return person
end

--- Schedules the next payday
---@param self Agency
function Agency:scheduleWages()
	self._schedule:add(self._clock:getTime() + self._config.wageIntervalMinutes, "wages_due")
end

--- Pays the team, and schedules the next payday
---@param self Agency
---@return integer paid
function Agency:payDay()
	local paid = self._hooks.payWages()
	self:scheduleWages()
	return paid
end

--- Schedules one of the headquarters' jobs to be finished
---@param self Agency
---@param job Job
function Agency:scheduleJobDone(job)
	self._schedule:add(job.doneAt, "job_done", { kind = job.kind, upgrade = job.upgrade })
end

--- A save from when there was one job at a time has an event that does not say which it is for
---@param self Agency
---@param job Job The one job of that save
function Agency:nameJobDone(job)
	for _, event in ipairs(self._data.schedule.entries) do
		if event.kind == "job_done" and not event.data.kind then
			event.data.kind, event.data.upgrade = job.kind, job.upgrade
		end
	end
end

--- Finishes one of the headquarters' jobs without waiting for its time
---@param self Agency
---@param job Job
---@return Job? finished
function Agency:finishJobNow(job)
	self._schedule:remove("job_done", function(data)
		return data.kind == job.kind and data.upgrade == job.upgrade
	end)
	return self:finishJob(job)
end

---@param self Agency
---@param which JobKey
---@return Job? finished
function Agency:finishJob(which)
	return self._hooks.finishJob(which)
end

--- Brings in the calls that arrive together, as many of them as there is room for
---@param self Agency
---@return Call[] calls
function Agency:openArrivals()
	local calls = {}
	for _ = 1, self._generator:callsAtOnce() do
		local call = self:openCall()
		if call then
			table.insert(calls, call)
		end
	end
	self:_keepRandomState()
	return calls
end

--- Brings in a call now, unless there are too many open, and schedules its expiry
---@param self Agency
---@param comeback Comeback? For a call that has come back, rather than a new one
---@return Call? call
function Agency:openCall(comeback)
	if #self:getCalls() >= self._hooks.mostCalls() then
		Log.debug("Call missed, too many open")
		return nil
	end

	local call = self._generator:make(self._clock:getTime(), comeback)
	self:_keepRandomState()
	if not call then
		Log.warning("No spot found for a call")
		return nil
	end

	call.id = self._hooks.takeId()
	self._data.calls[call.id] = call
	self._schedule:add(call.expiresAt, "call_expires", { callId = call.id })
	Log.info("Call arrived", { id = call.id, difficulty = call.difficulty, expiresAt = call.expiresAt })
	return call
end

--- Removes a call, which is nothing if it has gone already
---@param self Agency
---@param id integer
---@return boolean closed
function Agency:closeCall(id)
	if not self._data.calls[id] then
		return false
	end

	self._data.calls[id] = nil
	Log.info("Call closed", { id = id })
	return true
end

--- Schedules a call that was ignored, or whose mission failed, to come back, if it is going to
---@param self Agency
---@param call Call
function Agency:followUp(call)
	local comeback, wait = self._generator:comeback(call)
	self:_keepRandomState()
	if comeback then
		self._schedule:add(self._clock:getTime() + wait, "call_returns", comeback)
		Log.debug("Call will come back", { id = call.id, difficulty = comeback.difficulty, wait = wait })
	end
end

--- Closes a call that has run out, which counts as ignoring it
---@param self Agency
---@param id integer
---@return boolean expired False if it had gone already
function Agency:expireCall(id)
	local call = self:getCall(id)
	if not call then
		return false
	end

	self:closeCall(id)
	self._hooks.callIgnored(call)
	self:followUp(call)
	return true
end

--- Moves the open calls, and those due to come back, onto the map of a size, unless they are on it
---@param self Agency
---@param areas AreaMap[] By size
---@param size integer
function Agency:fitToMap(areas, size)
	local from = self._data.mapSize
	if from == size then
		return
	end

	local spots = {}
	for _, call in pairs(self._data.calls) do
		table.insert(spots, call)
	end
	for _, event in ipairs(self._data.schedule.entries) do
		if event.kind == "call_returns" then
			table.insert(spots, event.data)
		end
	end
	for _, spot in ipairs(spots) do
		spot.x, spot.y = AreaMove.move(areas, spot.x, spot.y, from, size)
	end
	self._data.mapSize = size
	Log.info("Calls moved to a new map", { from = from, to = size, count = #spots })
end

---@param self Agency
function Agency:_keepRandomState()
	self._data.randomState = self._random:getState()
end

---@param self Agency
---@param event ScheduledEvent
---@return AgencyNotice? notice
function Agency:_fire(event)
	local kind = eventKinds[event.kind]
	if not kind then
		Log.warning("Unknown event", { kind = event.kind })
		return
	end

	local notice = kind.handle(self, event.data)
	if notice then
		self._notice = notice
		if kind.pauses then
			self._clock:setSpeed(0)
		end
	end
	return notice
end

--- Lets real time pass. Events fall due at their own moment, and one that pauses the clock
--- stops it there, dropping the rest of the time.
---@param self Agency
---@param dt number Seconds
function Agency:update(dt)
	local remaining = self._clock:minutesIn(dt)
	while remaining > 0 do
		local next = self._schedule:peek()
		local now = self._clock:getTime()
		if next and next.at <= now + remaining then
			local step = math.max(0, next.at - now)
			self._clock:advance(step)
			remaining = remaining - step
			self._schedule:pop()
			self:_fire(next)
			if self._clock:isPaused() then
				break
			end
		else
			self._clock:advance(remaining)
			remaining = 0
		end
	end

	self._data.time = self._clock:getTime()
end

return Agency
