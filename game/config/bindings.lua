--- Which keys and mouse buttons give which commands (`core/input/input.lua`). An input gives one
--- command, so no two lines may have the same one.

---@type Binding[]
return {
	-- Travels to a stop on the map, and presses Continue after an incident
	{ command = "confirm", button = 1, gesture = "press" },

	-- Anywhere
	{ command = "fullscreen", key = "f" },

	-- Incident
	{ command = "select", button = 1 },
	{ command = "toggle_select", button = 1, modifier = "shift" },
	{ command = "drag_select", button = 1, gesture = "drag" },
	{ command = "pause", key = "space" },
	{ command = "slow", key = "s" },
	{ command = "select_all", key = "a" },
	{ command = "attack", key = "1" },
	{ command = "block", key = "2" },
	{ command = "heal", key = "3" },
}
