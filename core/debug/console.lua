local class = require("core.class")
local Log = require("core.log")

local LIST_ID = "ConsoleEntries"
local LIST_WIDTH, LIST_HEIGHT = 640, 300
local LEVEL_BOX_WIDTH = 100

---@type LogLevel[]
local LEVELS = { "DEBUG", "INFO", "WARNING", "ERROR" }

---@type table<LogLevel, number[]>
local LEVEL_COLOURS = {
	DEBUG = { 0.6, 0.6, 0.6, 1 },
	INFO = { 0.5, 0.8, 1, 1 },
	WARNING = { 1, 0.6, 0.1, 1 },
	ERROR = { 1, 0.3, 0.3, 1 },
}

--- The debug window showing the log. Its level dropdown sets the logger's level, so it changes what
--- the terminal prints too.
---@class Console
---@field _scrollToBottom fun(listId: string)
---@field _autoScroll boolean
local Console = class()

---@param scrollToBottom fun(listId: string) Scrolls a list box of the current window, before it begins
---@return Console
function Console.new(scrollToBottom)
	local self = setmetatable({ _scrollToBottom = scrollToBottom, _autoScroll = true }, Console)
	return self --[[@as Console]]
end

---@param self Console
---@param gui OverlayGui
function Console:_controls(gui)
	if gui.BeginComboBox("ConsoleLevel", { Selected = Log.getLevel(), W = LEVEL_BOX_WIDTH }) then
		for _, level in ipairs(LEVELS) do
			if gui.TextSelectable(level) then
				Log.setLevel(level)
			end
		end
		gui.EndComboBox()
	end

	gui.SameLine()
	if gui.CheckBox(self._autoScroll, "Auto-scroll") then
		self._autoScroll = not self._autoScroll
	end

	gui.SameLine()
	if gui.Button("Clear") then
		Log.clear()
	end
end

--- Adds the window's contents
---@param gui OverlayGui
function Console:draw(gui)
	self:_controls(gui)

	if self._autoScroll then
		self._scrollToBottom(LIST_ID)
	end

	gui.BeginListBox(LIST_ID, { W = LIST_WIDTH, H = LIST_HEIGHT })
	for _, entry in ipairs(Log.getEntries()) do
		if Log.isShown(entry.level) then
			local time = os.date("%H:%M:%S", entry.time) --[[@as string]]
			local text = entry.data and entry.message .. "  " .. entry.data or entry.message

			gui.Text(time)
			gui.SameLine()
			gui.Text(entry.level, { Color = LEVEL_COLOURS[entry.level] })
			gui.SameLine()
			gui.Text((text:gsub("\n", " "))) -- A row is one line high
		end
	end
	gui.EndListBox()
end

return Console
