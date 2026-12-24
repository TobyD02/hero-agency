local class = require("core.class")

---@class GameLogLine
---@field event CombatEvent The amount is the total for a heal that is still going on
---@field age number Seconds since it was last added to
---@field downed boolean Whether it took the target down

--- What the player is told has happened in an incident, newest last
---@class GameLog
---@field _lines GameLogLine[]
local GameLog = class()

--- The most lines kept
local LINES = 8
--- A heal that pauses for longer than this starts a new line
local HEAL_GAP = 1.8

---@return GameLog
function GameLog.new()
	return setmetatable({ _lines = {} }, GameLog) --[[@as GameLog]]
end

---@param name string
---@return string
local function capitalise(name)
	return (name:gsub("^%l", string.upper))
end

---@param line GameLogLine
---@return string
local function describe(line)
	local event = line.event
	if event.kind == "taunt" then
		local names = {}
		for index, unit in ipairs(event.targets) do
			names[index] = capitalise(unit:getName())
		end
		return capitalise(event.by:getName()) .. " used " .. event.ability .. " on " .. table.concat(names, ", ")
	end

	if event.kind == "noticed" then
		return capitalise(event.target:getName()) .. " was noticed"
	end

	local by, target = capitalise(event.by:getName()), capitalise(event.target:getName())
	if event.target == event.by then
		target = "themselves"
	end
	local text = by .. " used " .. event.ability .. " on " .. target

	if event.kind == "miss" then
		return text .. " and missed"
	elseif event.kind == "blocked" then
		return text .. ", who blocked it"
	elseif event.kind == "buff" then
		return text .. " (+" .. event.amount .. " " .. capitalise(event.stat) .. ")"
	elseif event.kind == "revive" then
		return text .. " and got them up"
	end

	-- Never "for 0", as something did happen
	text = text .. " for " .. math.max(1, math.floor(event.amount + 0.5))
	return line.downed and text .. " (down)" or text
end

--- The line of a heal that this one carries on
---@param self GameLog
---@param event CombatEvent
---@return GameLogLine?
function GameLog:_healUnderWay(event)
	if event.kind ~= "heal" then
		return
	end

	for _, line in ipairs(self._lines) do
		local other = line.event
		if other.kind == "heal" and other.by == event.by and other.target == event.target and line.age <= HEAL_GAP then
			return line
		end
	end
end

---@param self GameLog
---@param dt number Seconds of the incident's time
---@param events CombatEvent[] What has happened in that time
function GameLog:update(dt, events)
	for _, line in ipairs(self._lines) do
		line.age = line.age + dt
	end

	for _, event in ipairs(events) do
		local line = self:_healUnderWay(event)
		if line then
			line.event.amount = line.event.amount + event.amount
			line.age = 0
		else
			local copy = { kind = event.kind, by = event.by, target = event.target, targets = event.targets, ability = event.ability, amount = event.amount, stat = event.stat }
			local downed = event.kind == "hit" and not event.target:isAlive()
			table.insert(self._lines, { event = copy, age = 0, downed = downed })
			if #self._lines > LINES then
				table.remove(self._lines, 1)
			end
		end
	end
end

---@param self GameLog
---@return string[]
function GameLog:getLines()
	local lines = {}
	for index, line in ipairs(self._lines) do
		lines[index] = describe(line)
	end

	return lines
end

return GameLog
