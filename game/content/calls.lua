---@class CallDefinition
---@field name string What the player is told it is
---@field difficulty integer From 1 to 5
---@field stopType MissionStopType? Only for a single incident: which kind it is

--- What a call can be, by ID. Saved calls hold the ID, so one is never reused or renamed.
---@type table<string, CallDefinition>
return {
	mugging = { name = "Mugging", difficulty = 1, stopType = "combat" },
	street_fight = { name = "Street fight", difficulty = 1, stopType = "combat" },
	house_fire = { name = "House fire", difficulty = 1, stopType = "rescue" },
	collapse = { name = "Collapse", difficulty = 1, stopType = "rescue" },
	break_in = { name = "Break-in", difficulty = 2 },
	gang_trouble = { name = "Gang trouble", difficulty = 2 },
	warehouse_raid = { name = "Warehouse raid", difficulty = 3 },
	hostage_taking = { name = "Hostage taking", difficulty = 3 },
	bank_heist = { name = "Bank heist", difficulty = 4 },
	rampage = { name = "Rampage", difficulty = 4 },
	master_plan = { name = "Master plan", difficulty = 5 },
}
