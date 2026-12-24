--- What can happen at a time on the agency's schedule, by name. A new kind is a new entry: it says
--- whether it stops the clock, and what to do, through the agency's methods.

---@class AgencyNotice What the player is told of an event
---@field kind string
---@field callId integer?
---@field count integer? How many calls came in together
---@field amount integer? The money that went
---@field job Job? The headquarters work that was finished

---@class EventKind
---@field pauses boolean Whether the clock stops for it, when it gives a notice
---@field handle fun(agency: Agency, data: table): AgencyNotice? Nothing if there is nothing to tell

---@type table<string, EventKind>
return {
	call_arrives = {
		pauses = true,
		handle = function(agency)
			local calls = agency:openArrivals()
			agency:scheduleNextCall()
			if calls[1] then
				return { kind = "call_arrives", callId = calls[1].id, count = #calls }
			end
		end,
	},
	job_done = {
		pauses = true,
		handle = function(agency, data)
			local job = agency:finishJob(data --[[@as JobKey]])
			if job then
				return { kind = "job_done", job = job }
			end
		end,
	},
	wages_due = {
		pauses = false,
		handle = function(agency)
			local paid = agency:payDay()
			if paid > 0 then
				return { kind = "wages_due", amount = paid }
			end
		end,
	},
	newcomer_arrives = {
		pauses = false,
		handle = function(agency)
			if agency:welcomeNewcomer() then
				return { kind = "newcomer_arrives" }
			end
		end,
	},
	call_returns = {
		pauses = true,
		handle = function(agency, data)
			local call = agency:openCall(data --[[@as Comeback]])
			if call then
				return { kind = "call_returns", callId = call.id }
			end
		end,
	},
	call_expires = {
		pauses = false,
		handle = function(agency, data)
			if agency:expireCall(data.callId) then
				return { kind = "call_expires", callId = data.callId }
			end
		end,
	},
}
