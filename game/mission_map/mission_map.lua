local class = require("core.class")
local Constants = require("constants")
local Node = require("core.nodes.node")
local Vec2 = require("core.math.vec2")
local MissionStop = require("game.mission_map.mission_stop")
local SpriteSheet = require("core.graphics.sprite_sheet")
local Sprite = require("core.nodes.sprite")

---@class MissionMapEntry
---@field position Vec2
---@field stop MissionStop

---@class MissionMap : Node
---@field _map table<number, MissionMapEntry>
---@field _currentStop number
local MissionMap = class(Node)

local STOP_SPACING = 250

---@type table<MissionStopType, Sprite>
local SPRITE_MAP = {}

--- MissionMap should consist of stops.
--- There should be edges between stops (i.e. traversal path)
--- Each stop should have a type - corresponding to certain characteristics
---		- MissionMap probably doesn't need to worry about this though

---@return MissionMap
function MissionMap.new()
	local self = setmetatable(Node.new(), MissionMap) --[[@as MissionMap]]

	self._map = {}
	self._currentStop = 0

	local spriteSheet = SpriteSheet.new(Constants.ASSETS_PATH .. "Dungeon_Character_2.png", 16, 15, 0, 1)
	SPRITE_MAP = {
		combat = Sprite.new(spriteSheet:getRegion(1)),
		rescue = Sprite.new(spriteSheet:getRegion(10)),
		supply = Sprite.new(spriteSheet:getRegion(8)),
	}

	return self
end

---@return MissionStopType
local function getRandomStopType()
	---@type MissionStopType[]
	local stopTypes = { "combat", "rescue", "supply" }

	return stopTypes[math.random(1, #stopTypes)]
end

---@param self MissionMap
---@param numberOfFloors number
function MissionMap:generate(numberOfFloors)
	self._map = {}

	---@type MissionStop[][]
	local floors = {}

	local nextStopId = 1

	-- Pass 1: Generate stops
	for floor = 1, numberOfFloors do
		local stopsOnFloor = math.random(1, 4)

		floors[floor] = {}

		for stopIndex = 1, stopsOnFloor do
			--- We *2 for spacing
			local x = (stopIndex - (stopsOnFloor + 1) / 2) * STOP_SPACING
			local y = -(floor - 1) * STOP_SPACING

			local stop = MissionStop.new(nextStopId, getRandomStopType(), {})

			self:addMissionStop(Vec2.new(x, y), stop)
			table.insert(floors[floor], stop)

			nextStopId = nextStopId + 1
		end
	end

	-- Pass 2: Connect adjacent floors
	for floor = 1, numberOfFloors - 1 do
		local currentFloor = floors[floor]
		local nextFloor = floors[floor + 1]

		-- Every stop on the current floor connects upwards
		for _, stop in ipairs(currentFloor) do
			local connected = nextFloor[math.random(#nextFloor)]
			table.insert(stop.connections, connected.id)
		end

		-- Every stop on the next floor has a connection from below
		for _, stop in ipairs(nextFloor) do
			local connected = currentFloor[math.random(#currentFloor)]
			table.insert(connected.connections, stop.id)
		end
	end
end

---@param self MissionMap
---@param position Vec2
---@param stop MissionStop
function MissionMap:addMissionStop(position, stop)
	self._map[stop.id] = { position = position, stop = stop }
end

function MissionMap:draw()
	love.graphics.setColor(0.5, 0.5, 0.5)

	for _, entry in pairs(self._map) do
		for _, connectedId in ipairs(entry.stop.connections) do
			local stopX, stopY = entry.position:xy()
			local connectedX, connectedY = self._map[connectedId].position:xy()

			love.graphics.line(stopX, stopY, connectedX, connectedY)
		end
	end

	for _, entry in pairs(self._map) do
		local sprite = SPRITE_MAP[entry.stop.type]
		sprite:setPosition(Vec2.new(entry.position:xy()))
		sprite:setScale(Vec2.ONE * 5)
		sprite:draw()
	end
end

return MissionMap
