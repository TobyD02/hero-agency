--- Minutes of game time, as the player reads them
---@class GameTime
local GameTime = {}

local MINUTES_PER_HOUR = 60
local HOURS_PER_DAY = 24
local MINUTES_PER_DAY = MINUTES_PER_HOUR * HOURS_PER_DAY

--- The day and the time on the clock, such as "Day 2, 09:30"
---@param minutes number Since the start
---@param startHour number The hour of the day the start was at
---@return string
function GameTime.clock(minutes, startHour)
	local total = math.floor(minutes) + startHour * MINUTES_PER_HOUR
	local day = math.floor(total / MINUTES_PER_DAY) + 1
	local ofDay = total % MINUTES_PER_DAY
	return string.format(
		"Day %d, %02d:%02d",
		day,
		math.floor(ofDay / MINUTES_PER_HOUR),
		ofDay % MINUTES_PER_HOUR
	)
end

--- A length of time, such as "40m", "5h 20m" or, from two days, "3d 04h"
---@param minutes number
---@return string
function GameTime.length(minutes)
	local whole = math.max(0, math.ceil(minutes))
	local hours = math.floor(whole / MINUTES_PER_HOUR)
	if hours == 0 then
		return string.format("%dm", whole)
	end

	if hours >= HOURS_PER_DAY * 2 then
		return string.format("%dd %02dh", math.floor(hours / HOURS_PER_DAY), hours % HOURS_PER_DAY)
	end

	return string.format("%dh %02dm", hours, whole % MINUTES_PER_HOUR)
end

return GameTime
