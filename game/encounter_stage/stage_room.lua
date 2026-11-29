local Node = require("core.nodes.node")
local StageRoomConnection = require("game.encounter_stage.stage_room_connection").StageRoomConnection
local ConnectionDirection = require("game.encounter_stage.stage_room_connection").ConnectionDirection
local Vec2 = require("core.math.vec2")
local Constants = require("constants")

---@class StageRoom : Node
---@field _connections StageRoomConnection[]
---@field _cells number[][]
local StageRoom = {}
StageRoom.__index = StageRoom

setmetatable(StageRoom, { __index = Node })

---@generic TStageRoom : StageRoom
---@param self TStageRoom
---@param cells number[][]
---@param connections StageRoomConnection[]
---@return TStageRoom
function StageRoom:new(cells, connections)
	local obj = Node.new(self)
	setmetatable(obj, self)

	obj._cells = cells
	obj._connections = connections

	return obj
end

---@param self StageRoom
---@param other StageRoom
---@param connectionDirection ConnectionDirection
function StageRoom:connect(other, connectionDirection)
	local connectionPoint = nil
	for _, connection in ipairs(self._connections) do
		if connection._connectionDirection == connectionDirection then
			connectionPoint = connection
		end
	end

	if connectionPoint == nil then
		error("Cannot connect")
	end

	local otherRoomConnectionPoint = nil
	--- Check if other room has opposite connection point (i.e. left should connect to right)
	for _, connection in ipairs(other._connections) do
		if connection._connectionDirection == ConnectionDirection.opposite(connectionDirection) then
			otherRoomConnectionPoint = connection
		end
	end

	if otherRoomConnectionPoint == nil then
		error("Cannot connection")
	end

	--- Set room to the correct connection point - i.e. move local position so that connectionPoint == other._position + otherRoomConnectionPoint._position
	local DirectionVectors = {
		[ConnectionDirection.left] = Vec2.LEFT,
		[ConnectionDirection.right] = Vec2.RIGHT,
		[ConnectionDirection.up] = Vec2.UP,
		[ConnectionDirection.down] = Vec2.DOWN,
	}

	self:setPosition(
		other._position
			+ (
					otherRoomConnectionPoint._connectionPosition
					+ DirectionVectors[ConnectionDirection.opposite(connectionDirection)]
					- connectionPoint._connectionPosition
				)
				* Constants.TILE_SIZE
	)
end

return StageRoom
