local Node = require("core.nodes.node")
local Vec2 = require("core.math.vec2")
local EncounterRoom = require("game.encounter_map.encounter_map_room")
local SpriteSheet = require("core.graphics.sprite_sheet")
local Sprite = require("core.nodes.sprite")

---@class Encounter : Node
---@field _map table<number, table<Vec2, EncounterRoom>>
---@field _currentRoom number
local Encounter = {}
Encounter.__index = Encounter

setmetatable(Encounter, { __index = Node })

ROOM_SPACING = 250

---@type table<EncounterRoomType, Sprite>
local SPRITE_MAP = {}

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
	obj._currentRoom = 0

	local spriteSheet = SpriteSheet:new("Dungeon_Character_2.png", 16, 15, 0, 1)
	---@type table<EncounterRoomType, Sprite>
	SPRITE_MAP = {
		battle = Sprite:new(spriteSheet:getRegion(1)),
		rescue = Sprite:new(spriteSheet:getRegion(10)),
		shop = Sprite:new(spriteSheet:getRegion(8)),
	}

	setmetatable(obj, self)
	return obj
end

function _getRandomRoomType()
	---@type EncounterRoomType[]
	local roomTypes = { "battle", "rescue", "shop" }

	return roomTypes[math.random(1, #roomTypes)]
end

---@param self Encounter
---@param numberOfFloors number
function Encounter:generate(numberOfFloors)
	self._map = {}

	---@type EncounterRoom[][]
	local floors = {}

	local nextRoomId = 1

	-- Pass 1: Generate rooms
	for floor = 1, numberOfFloors do
		local roomsOnFloor = math.random(1, 4)

		floors[floor] = {}

		for roomIndex = 1, roomsOnFloor do
			--- We *2 for spacing
			local x = (roomIndex - (roomsOnFloor + 1) / 2) * ROOM_SPACING
			local y = -(floor - 1) * ROOM_SPACING

			local room = EncounterRoom:new(nextRoomId, _getRandomRoomType(), {})

			self:addEncounterRoom(Vec2:new(x, y), room)
			table.insert(floors[floor], room)

			nextRoomId = nextRoomId + 1
		end
	end

	-- Pass 2: Connect adjacent floors
	for floor = 1, numberOfFloors - 1 do
		local currentFloor = floors[floor]
		local nextFloor = floors[floor + 1]

		-- Every room on the current floor connects upwards
		for _, room in ipairs(currentFloor) do
			local connected = nextFloor[math.random(#nextFloor)]
			table.insert(room._connections, connected._id)
		end

		-- Every room on the next floor has a connection from below
		for _, room in ipairs(nextFloor) do
			local connected = currentFloor[math.random(#currentFloor)]
			table.insert(connected._connections, room._id)
		end
	end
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

			love.graphics.line(roomX, roomY, connectedX, connectedY)
		end
	end

	for _, roomData in pairs(self._map) do
		local pos, room = roomData[1], roomData[2]

		local sprite = SPRITE_MAP[room._type]
		sprite:setPosition(Vec2:new(pos._x, pos._y))
		sprite:setScale(Vec2.ONE * 5)
		sprite:draw()
	end
end

return Encounter
