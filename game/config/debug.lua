--- Debugging settings
---@type { logLevel: LogLevel, debugMode: boolean, toggleKey: string }
return {
	--- "DEBUG", "INFO", "WARNING" or "ERROR": lower levels are not shown
	logLevel = "INFO",
	--- Whether the game runs with the debug windows
	debugMode = true,
	--- Shows and hides them. Not in `bindings.lua`: the overlay sees keys before the game does.
	toggleKey = "`",
}
