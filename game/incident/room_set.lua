--- The rooms that layouts are generated from. A start room has a place for each of the most a squad
--- can be. Any other room has villain and civilian places, and one place for the boss.

---@class RoomSet
---@field start Room[]
---@field ordinary Room[]

---@type RoomSet
return {
	start = {
		require("game.incident.rooms.start"),
		require("game.incident.rooms.start_lobby"),
		require("game.incident.rooms.start_yard"),
	},
	ordinary = {
		require("game.incident.rooms.aisles"),
		require("game.incident.rooms.atrium"),
		require("game.incident.rooms.corner"),
		require("game.incident.rooms.crossroads"),
		require("game.incident.rooms.gallery"),
		require("game.incident.rooms.long"),
		require("game.incident.rooms.offices"),
		require("game.incident.rooms.pillars"),
		require("game.incident.rooms.small"),
	},
}
