local class = require("core.class")

--- Something that will happen at a time. `data` is plain, so that a schedule can be saved.
---@class ScheduledEvent
---@field at number Minutes
---@field kind string What happens, by name
---@field data table
---@field seq integer Order of adding, which settles events at the same time

--- What a schedule is saved as
---@class ScheduleData
---@field entries ScheduledEvent[]
---@field nextSeq integer

--- A queue of events by time, earliest first, and in the order added for the same time
---@class Schedule
---@field _data ScheduleData Kept sorted
local Schedule = class()

---@return ScheduleData
function Schedule.emptyData()
	return { entries = {}, nextSeq = 1 }
end

--- Works on the data it is given, so what it holds is always what to save
---@param data ScheduleData
---@return Schedule
function Schedule.new(data)
	local self = setmetatable({ _data = data }, Schedule)
	return self --[[@as Schedule]]
end

---@param first ScheduledEvent
---@param second ScheduledEvent
---@return boolean
local function earlier(first, second)
	if first.at ~= second.at then
		return first.at < second.at
	end
	return first.seq < second.seq
end

---@param self Schedule
---@param at number
---@param kind string
---@param data table? Plain values only
function Schedule:add(at, kind, data)
	local entries = self._data.entries
	table.insert(entries, { at = at, kind = kind, data = data or {}, seq = self._data.nextSeq })
	self._data.nextSeq = self._data.nextSeq + 1
	table.sort(entries, earlier)
end

--- The next event, left in place
---@param self Schedule
---@return ScheduledEvent?
function Schedule:peek()
	return self._data.entries[1]
end

--- Takes the next event out
---@param self Schedule
---@return ScheduledEvent?
function Schedule:pop()
	return table.remove(self._data.entries, 1)
end

--- Takes out the events of a kind, so that none of them happens
---@param self Schedule
---@param kind string
---@param matches (fun(data: table): boolean)? Takes out only those whose data it accepts
function Schedule:remove(kind, matches)
	local entries = self._data.entries
	for index = #entries, 1, -1 do
		if entries[index].kind == kind and (not matches or matches(entries[index].data)) then
			table.remove(entries, index)
		end
	end
end

--- Whether any event of a kind is waiting
---@param self Schedule
---@param kind string
---@return boolean
function Schedule:has(kind)
	for _, entry in ipairs(self._data.entries) do
		if entry.kind == kind then
			return true
		end
	end

	return false
end

return Schedule
