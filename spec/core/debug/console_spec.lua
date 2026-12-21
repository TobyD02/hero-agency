local Console = require("core.debug.console")
local Log = require("core.log")

--- A GUI that keeps the text shown: tests set `clicked` to the widget to answer
---@return table<string, any> gui
local function newGui()
	---@type table<string, any>
	local gui = { clicked = nil, shown = {} }
	for _, name in ipairs({ "EndComboBox", "SameLine", "BeginListBox", "EndListBox" }) do
		gui[name] = function() end
	end
	gui.BeginComboBox = function()
		return true
	end
	gui.TextSelectable = function(label)
		return label == gui.clicked
	end
	gui.Button = gui.TextSelectable
	gui.CheckBox = function(_, label)
		return label == gui.clicked
	end
	gui.Text = function(label)
		gui.shown[#gui.shown + 1] = label
	end
	return gui
end

--- One frame, returning the text of its rows
---@param console Console
---@param gui table
---@param clicked string?
---@return string
local function draw(console, gui, clicked)
	gui.clicked, gui.shown = clicked, {}
	console:draw(gui --[[@as OverlayGui]])
	return table.concat(gui.shown, " ")
end

describe("Console", function()
	before_each(Log.reset)

	it("shows each entry's level, message and data", function()
		Log.info("Door opened", { id = 3 })

		assert.matches("%d%d:%d%d:%d%d INFO Door opened  {id=3}", draw(Console.new(function() end), newGui()))
	end)

	it("sets the level from the dropdown, hiding lower entries", function()
		Log.debug("small")
		Log.error("big")
		local console, gui = Console.new(function() end), newGui()

		draw(console, gui, "WARNING")
		local text = draw(console, gui)

		assert.are.equal("WARNING", Log.getLevel())
		assert.is_nil(text:find("small"))
		assert.matches("big", text)
	end)

	it("clears the log", function()
		Log.info("old")
		local console, gui = Console.new(function() end), newGui()

		draw(console, gui, "Clear")

		assert.are.same({}, Log.getEntries())
	end)

	it("scrolls to the bottom until auto-scroll is turned off", function()
		local scroll = spy.new(function() end)
		local gui = newGui()
		local console = Console.new(function(id)
			scroll(id)
		end)

		draw(console, gui)
		draw(console, gui, "Auto-scroll")
		draw(console, gui)

		assert.spy(scroll).was.called(1)
	end)
end)
