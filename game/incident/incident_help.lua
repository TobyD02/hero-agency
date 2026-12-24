--- The help along the bottom of an incident, a row to a line
---@type HelpEntry[][]
return {
	{ { command = "select", text = "select, move, attack or save" }, { command = "treat", text = "treat" } },
	{ { command = "drag_select", text = "select several" }, { command = "toggle_select", text = "add, remove or queue" } },
	{
		{ command = "pause", text = "pause" },
		{ command = "slow", text = "slow" },
		{ command = "grid", text = "priorities" },
		{ command = "toggle_auto", text = "auto" },
	},
	{ { command = "pan", text = "pan" } },
	{ { command = "zoom_in", text = "zoom in" }, { command = "zoom_out", text = "zoom out" } },
	{
		{ command = "select_all", text = "select all or none" },
		{ command = "group_1", last = "group_8", text = "select a group" },
	},
	{ { command = "fullscreen", text = "fullscreen" }, { command = "mute", text = "mute" } },
}
