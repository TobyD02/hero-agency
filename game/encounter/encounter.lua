local Node = require("core.nodes.node")
local Vec2 = require("core.math.vec2")
local EncounterRoom = require("game.encounter.encounter_room")

---@class Encounter : Node
---@field _map table<number, table<Vec2, EncounterRoom>>
---@field _current_room number
local Encounter = {}
Encounter.__index = Encounter

setmetatable(Encounter, { __index = Node })

ROOM_SIZE = 10

---@type table<EncounterRoomType, table<number, number, number>>
local COLOR_MAP = {
	battle = { 0.5, 0.2, 0.8 },
	rescue = { 0.1, 0.2, 0.6 },
	shop = { 0.8, 0.6, 0.2 },
}

--- Encounter should consist of rooms.
--- There should be edges between rooms (i.e. traversal path)
--- Each room should have a type - corresponding to certain characteristics
---		- Encounter probably doesn't need to worry about this though

---@generic TEncounter : Encounter
---@param self TEncounter
---@return TEncounter
function Encounter:new()
	local obj = Node.new(self)

	obj._map = {}
	obj._curent_room = 0

	setmetatable(obj, self)
	return obj
end

---@param self Encounter
---@param position Vec2
---@param room EncounterRoom
function Encounter:addEncounterRoom(position, room)
	self._map[room._id] = { position, room }
end

function Encounter:draw()
	love.graphics.setColor(0.5, 0.5, 0.5)

	for _, roomData in pairs(self._map) do
		local roomPos, room = roomData[1], roomData[2]
		for _, connectedData in ipairs(room._connections) do
			local connectedPos = self._map[connectedData][1]

			roomX, roomY = roomPos:xy()
			connectedX, connectedY = connectedPos:xy()

			love.graphics.line(
				roomX + ROOM_SIZE / 2,
				roomY + ROOM_SIZE / 2,
				connectedX + ROOM_SIZE / 2,
				connectedY + ROOM_SIZE / 2
			)
		end
	end

	for _, roomData in pairs(self._map) do
		local pos, room = roomData[1], roomData[2]

		love.graphics.setColor(COLOR_MAP[room._type])
		love.graphics.rectangle("fill", pos._x, pos._y, ROOM_SIZE, ROOM_SIZE)
	end
end

return Encounter
