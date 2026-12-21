local Log = require("core.log")

--- Writes plain tables to a file as Lua, and reads them back. It is given the file functions, so it
--- works with any storage and is tested without one.
---@class SaveFiles
---@field read fun(path: string): string? The file's text, or nil if there is none
---@field write fun(path: string, text: string): boolean?, string? Whether it worked, and why not

local Save = {}

local INDENT = "\t"
--- What compiled Lua starts with. `loadstring` would run it, and it is not checked.
local BYTECODE_MARK = "\27"

--- Keys in an order that doesn't change, so the same table always gives the same text
---@param table_ table
---@return any[]
local function sortedKeys(table_)
	local keys = {}
	for key in pairs(table_) do
		table.insert(keys, key)
	end
	table.sort(keys, function(a, b)
		local typeA, typeB = type(a), type(b)
		if typeA ~= typeB then
			return typeA == "number"
		end
		return a < b
	end)

	return keys
end

---@param value any
---@param depth integer
---@return string
local function serialise(value, depth)
	local kind = type(value)
	if kind == "string" then
		return string.format("%q", value)
	elseif kind == "number" then
		assert(value == value and math.abs(value) ~= math.huge, "cannot save NaN or infinity")
		return string.format("%.17g", value)
	elseif kind == "boolean" then
		return tostring(value)
	elseif kind ~= "table" then
		error("cannot save a " .. kind)
	end

	local inner = string.rep(INDENT, depth + 1)
	local lines = {}
	for _, key in ipairs(sortedKeys(value)) do
		local name = type(key) == "string" and string.format("[%q]", key) or "[" .. serialise(key, 0) .. "]"
		table.insert(lines, inner .. name .. " = " .. serialise(value[key], depth + 1) .. ",")
	end
	if #lines == 0 then
		return "{}"
	end

	return "{\n" .. table.concat(lines, "\n") .. "\n" .. string.rep(INDENT, depth) .. "}"
end

--- The table as text that `parse` reads back. It holds only tables, strings, numbers and booleans.
---@param data table
---@return string
function Save.serialise(data)
	return "return " .. serialise(data, 0) .. "\n"
end

--- Reads text made by `serialise`. The text runs with no access to anything, so a damaged or
--- altered file can do nothing but fail.
---@param text string
---@return table? data
---@return string? problem
function Save.parse(text)
	if text:sub(1, 1) == BYTECODE_MARK then
		return nil, "the save is compiled code"
	end
	local chunk, problem = loadstring(text, "save")
	if not chunk then
		return nil, problem
	end
	setfenv(chunk, {})
	local ok, data = pcall(chunk)
	if not ok then
		return nil, tostring(data)
	end
	if type(data) ~= "table" then
		return nil, "the save holds no table"
	end

	return data
end

--- Writes the table to `path`
---@param files SaveFiles
---@param path string
---@param data table
---@return boolean saved
function Save.write(files, path, data)
	local ok, text = pcall(Save.serialise, data)
	if not ok then
		Log.error("Could not save", { path = path, problem = text })
		return false
	end

	local written, problem = files.write(path, text)
	if not written then
		Log.error("Could not save", { path = path, problem = problem })
		return false
	end

	Log.info("Saved", { path = path })
	return true
end

--- Reads the table at `path`. A missing file gives nil quietly, and an unreadable one gives nil
--- with a warning.
---@param files SaveFiles
---@param path string
---@return table? data
function Save.read(files, path)
	local text = files.read(path)
	if not text then
		return nil
	end

	local data, problem = Save.parse(text)
	if not data then
		Log.warning("Could not read the save", { path = path, problem = problem })
		return nil
	end

	Log.info("Loaded", { path = path })
	return data
end

return Save
