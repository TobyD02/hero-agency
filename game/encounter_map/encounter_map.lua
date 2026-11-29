local Node = require("core.nodes.node")
local Vec2 = require("core.math.vec2")
local EncounterMapStage = require("game.encounter_map.encounter_map_stage")
local SpriteSheet = require("core.graphics.sprite_sheet")
local Sprite = require("core.nodes.sprite")

---@class EncounterMap : Node
---@field _map table<number, table<Vec2, EncounterMapStage>>
---@field _currentStage number
local EncounterMap = {}
EncounterMap.__index = EncounterMap

setmetatable(EncounterMap, { __index = Node })

ROOM_SPACING = 250

---@type table<EncounterMapStageType, Sprite>
local SPRITE_MAP = {}

--- EncounterMap should consist of stages.
--- There should be edges between stages (i.e. traversal path)
--- Each stage should have a type - corresponding to certain characteristics
---		- EncounterMap probably doesn't need to worry about this though

---@generic TEncounterMap : EncounterMap
---@param self TEncounterMap
---@return TEncounterMap
function EncounterMap:new()
	local obj = Node.new(self)

	obj._map = {}
	obj._currentStage = 0

	local spriteSheet = SpriteSheet:new("Dungeon_Character_2.png", 16, 15, 0, 1)
	---@type table<EncounterMapStageType, Sprite>
	SPRITE_MAP = {
		battle = Sprite:new(spriteSheet:getRegion(1)),
		rescue = Sprite:new(spriteSheet:getRegion(10)),
		shop = Sprite:new(spriteSheet:getRegion(8)),
	}

	setmetatable(obj, self)
	return obj
end

function _getRandomStageType()
	---@type EncounterMapStageType[]
	local stageTypes = { "battle", "rescue", "shop" }

	return stageTypes[math.random(1, #stageTypes)]
end

---@param self EncounterMap
---@param numberOfFloors number
function EncounterMap:generate(numberOfFloors)
	self._map = {}

	---@type EncounterMapStage[][]
	local floors = {}

	local nextStageId = 1

	-- Pass 1: Generate stages
	for floor = 1, numberOfFloors do
		local stagesOnFloor = math.random(1, 4)

		floors[floor] = {}

		for stageIndex = 1, stagesOnFloor do
			--- We *2 for spacing
			local x = (stageIndex - (stagesOnFloor + 1) / 2) * ROOM_SPACING
			local y = -(floor - 1) * ROOM_SPACING

			local stage = EncounterMapStage:new(nextStageId, _getRandomStageType(), {})

			self:addEncounterMapStage(Vec2:new(x, y), stage)
			table.insert(floors[floor], stage)

			nextStageId = nextStageId + 1
		end
	end

	-- Pass 2: Connect adjacent floors
	for floor = 1, numberOfFloors - 1 do
		local currentFloor = floors[floor]
		local nextFloor = floors[floor + 1]

		-- Every stage on the current floor connects upwards
		for _, stage in ipairs(currentFloor) do
			local connected = nextFloor[math.random(#nextFloor)]
			table.insert(stage._connections, connected._id)
		end

		-- Every stage on the next floor has a connection from below
		for _, stage in ipairs(nextFloor) do
			local connected = currentFloor[math.random(#currentFloor)]
			table.insert(connected._connections, stage._id)
		end
	end
end

---@param self EncounterMap
---@param position Vec2
---@param stage EncounterMapStage
function EncounterMap:addEncounterMapStage(position, stage)
	self._map[stage._id] = { position, stage }
end

function EncounterMap:draw()
	love.graphics.setColor(0.5, 0.5, 0.5)

	for _, stageData in pairs(self._map) do
		local stagePos, stage = stageData[1], stageData[2]
		for _, connectedData in ipairs(stage._connections) do
			local connectedPos = self._map[connectedData][1]

			stageX, stageY = stagePos:xy()
			connectedX, connectedY = connectedPos:xy()

			love.graphics.line(stageX, stageY, connectedX, connectedY)
		end
	end

	for _, stageData in pairs(self._map) do
		local pos, stage = stageData[1], stageData[2]

		local sprite = SPRITE_MAP[stage._type]
		sprite:setPosition(Vec2:new(pos._x, pos._y))
		sprite:setScale(Vec2.ONE * 5)
		sprite:draw()
	end
end

return EncounterMap
