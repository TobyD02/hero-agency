--- What can happen at a time on the agency's schedule, by name. A new kind is a new entry: it says
--- whether it stops the clock, and what to do, through the agency's methods.

---@class AgencyNotice What the player is told of an event
---@field kind string
---@field callId integer?

---@class EventKind
---@field pauses boolean Whether the clock stops for it, when it gives a notice
---@field handle fun(agency: Agency, data: table): AgencyNotice? Nothing if there is nothing to tell

---@type table<string, EventKind>
return {
	call_arrives = {
		pauses = true,
		handle = function(agency)
			local call = agency:openCall()
			agency:scheduleNextCall()
			if call then
				return { kind = "call_arrives", callId = call.id }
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
