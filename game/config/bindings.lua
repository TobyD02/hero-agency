--- Which keys and mouse buttons give which commands (`core/input/input.lua`). An input gives one
--- command, so no two lines may have the same one.

---@type Binding[]
return {
	-- Travels to a stop on the map, and presses Continue after an incident
	{ command = "confirm", button = 1, gesture = "press" },

	-- Anywhere
	{ command = "fullscreen", key = "f" },
	{ command = "mute", key = "m" },

	-- Incident
	{ command = "select", button = 1 },
	{ command = "toggle_select", button = 1, modifier = "shift" },
	{ command = "drag_select", button = 1, gesture = "drag" },
	{ command = "pause", key = "space" },
	{ command = "slow", key = "s" },
	{ command = "select_all", key = "a" },
	{ command = "fight", key = "1" },
	{ command = "support", key = "2" },
	{ command = "objective", key = "3" },
	{ command = "centre", key = "c" },
	{ command = "zoom_in", key = "=" },
	{ command = "zoom_in", wheel = "up" },
	{ command = "zoom_out", key = "-" },
	{ command = "zoom_out", wheel = "down" },
	-- These pan for as long as they are held
	{ command = "pan", button = 2, gesture = "drag" },
	{ command = "pan", button = 3, gesture = "drag" },
	{ command = "pan_left", key = "left" },
	{ command = "pan_right", key = "right" },
	{ command = "pan_up", key = "up" },
	{ command = "pan_down", key = "down" },
}
