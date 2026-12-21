local corner = require("game.incident.rooms.corner")
local long = require("game.incident.rooms.long")
local small = require("game.incident.rooms.small")
local start = require("game.incident.rooms.start")

--- The rooms every incident is played on, until arrangements are generated
---@type RoomPlacement[]
return {
	{ room = small, column = 1, row = 1 },
	{ room = long, column = 2, row = 1 },
	{ room = corner, column = 1, row = 2 },
	{ room = small, column = 3, row = 2 },
	{ room = start, column = 1, row = 3 },
}
