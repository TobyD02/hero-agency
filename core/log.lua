--- The one logger: `require` it anywhere and call `Log.info("message", { data = 12 })`. Every entry
--- is kept in a capped history. Nothing is printed until `configure` gives it an output.

---@alias LogLevel "DEBUG"|"INFO"|"WARNING"|"ERROR"

---@class LogEntry
---@field time integer Seconds since the epoch
---@field level LogLevel
---@field message string
---@field data string? Formatted when logged, so later changes to the values don't show

---@class LogSettings
---@field level LogLevel? Lowest level that is output
---@field output fun(line: string)?
---@field clock (fun(): integer)?

---@type table<LogLevel, integer>
local RANKS = { DEBUG = 1, INFO = 2, WARNING = 3, ERROR = 4 }

local HISTORY_SIZE = 1000
local MAX_DATA_DEPTH = 3
--- Width of the longest level name
local LEVEL_WIDTH = 7

local Log = {}

---@type LogLevel
local minLevel
---@type fun(line: string)?
local output
---@type fun(): integer
local clock
--- A ring: once full, `oldest` is the next entry to be replaced
---@type LogEntry[]
local history
---@type integer
local oldest

---@param value unknown
---@param depth integer
---@return string
local function formatValue(value, depth)
	if type(value) == "string" then
		return (string.format("%q", value):gsub("\\\n", "\\n"))
	end
	if type(value) ~= "table" then
		return tostring(value)
	end
	-- The depth limit also stops tables that contain themselves
	if depth > MAX_DATA_DEPTH then
		return "{...}"
	end

	local keys = {}
	for key in pairs(value) do
		keys[#keys + 1] = key
	end
	table.sort(keys, function(a, b)
		if type(a) == "number" and type(b) == "number" then
			return a < b
		end
		return tostring(a) < tostring(b)
	end)

	local parts = {}
	for index, key in ipairs(keys) do
		local text = formatValue(value[key], depth + 1)
		parts[index] = key == index and text or tostring(key) .. "=" .. text
	end
	return "{" .. table.concat(parts, ", ") .. "}"
end

---@param level LogLevel
---@return boolean
function Log.isShown(level)
	return RANKS[level] >= RANKS[minLevel]
end

---@param entry LogEntry
---@return string
function Log.format(entry)
	local time = os.date("%H:%M:%S", entry.time) --[[@as string]]
	local line = string.format("%s %-" .. LEVEL_WIDTH .. "s %s", time, entry.level, entry.message)
	if entry.data then
		line = line .. "  " .. entry.data
	end
	return line
end

---@param level LogLevel
---@param message string
---@param data? unknown
local function record(level, message, data)
	---@type LogEntry
	local entry = { time = clock(), level = level, message = message }
	if data ~= nil then
		entry.data = formatValue(data, 1)
	end

	if #history < HISTORY_SIZE then
		history[#history + 1] = entry
	else
		history[oldest] = entry
		oldest = oldest % HISTORY_SIZE + 1
	end

	if output and Log.isShown(level) then
		output(Log.format(entry))
	end
end

---@param message string
---@param data? unknown
function Log.debug(message, data)
	record("DEBUG", message, data)
end

---@param message string
---@param data? unknown
function Log.info(message, data)
	record("INFO", message, data)
end

---@param message string
---@param data? unknown
function Log.warning(message, data)
	record("WARNING", message, data)
end

---@param message string
---@param data? unknown
function Log.error(message, data)
	record("ERROR", message, data)
end

---@param level LogLevel
function Log.setLevel(level)
	assert(RANKS[level], "unknown log level: " .. tostring(level))
	minLevel = level
end

---@return LogLevel
function Log.getLevel()
	return minLevel
end

--- The history, oldest first, including levels below the current one
---@return LogEntry[]
function Log.getEntries()
	local entries = {}
	for offset = 0, #history - 1 do
		entries[#entries + 1] = history[(oldest - 1 + offset) % #history + 1]
	end
	return entries
end

--- Forgets the history
function Log.clear()
	history, oldest = {}, 1
end

--- Forgets the history and settings
function Log.reset()
	minLevel, output, clock = "DEBUG", nil, os.time
	Log.clear()
end

---@param settings LogSettings
function Log.configure(settings)
	if settings.level then
		Log.setLevel(settings.level)
	end
	output = settings.output or output
	clock = settings.clock or clock
end

Log.reset()

return Log
