local class = require("core.class")
local Node = require("core.nodes.node")
local StageRoomConnection = require("game.encounter_stage.stage_room_connection")
local Vec2 = require("core.math.vec2")
local Constants = require("constants")

---@class StageRoom : Node
---@field _connections StageRoomConnection[]
---@field _cells number[][]
local StageRoom = class(Node)

---@param cells number[][]
---@param connections StageRoomConnection[]
---@return StageRoom
function StageRoom.new(cells, connections)
	local self = setmetatable(Node.new(), StageRoom) --[[@as StageRoom]]

	self._cells = cells
	self._connections = connections

	return self
end

---@return number[][]
function StageRoom:getCells()
	return self._cells
end

---@param self StageRoom
---@param other StageRoom
function StageRoom:connect(other)
	local connectionPoint = nil
	local otherRoomConnectionPoint = nil

	for _, connection in ipairs(self._connections) do
		if connection.connected then
			goto continue
		end

		for _, otherConnection in ipairs(other._connections) do
			if
				not otherConnection.connected
				and otherConnection.direction == connection.direction:opposite()
			then
				connectionPoint = connection
				otherRoomConnectionPoint = otherConnection
				break
			end
		end

		if connectionPoint then
			break
		end

		::continue::
	end

	if connectionPoint == nil or otherRoomConnectionPoint == nil then
		error("No compatible connection points available")
	end

	-- Align connection points
	self:setPosition(
		other._position
			+ (
					otherRoomConnectionPoint.position
					+ connectionPoint.direction:opposite()
					- connectionPoint.position
				)
				* Constants.TILE_SIZE
	)

	---@todo maybe include a reference to the room
	connectionPoint:setConnected(true)
	otherRoomConnectionPoint:setConnected(true)
end

--- Shapes

---@param size number
---@param position Vec2?
---@return StageRoom
function StageRoom.newBox(size, position)
	local middleIndex = math.floor((size + 1) / 2)
	local middlePosition = middleIndex - 1

	local layout = {}
	for y = 1, size do
		local row = {}
		for x = 1, size do
			if y == 1 or y == size or x == 1 or x == size then
				table.insert(row, 1)
			else
				table.insert(row, 0)
			end

			if y == middleIndex then
				row[x] = 0 --- Horizontal Entrypoints
			end

			if x == middleIndex then
				row[x] = 0 --- Vertical Entrypoints
			end
		end
		table.insert(layout, row)
	end

	local connections = {
		StageRoomConnection.new(Vec2.RIGHT, Vec2.new(size - 1, middlePosition)),
		StageRoomConnection.new(Vec2.LEFT, Vec2.new(0, middlePosition)),
		StageRoomConnection.new(Vec2.UP, Vec2.new(middlePosition, 0)),
		StageRoomConnection.new(Vec2.DOWN, Vec2.new(middlePosition, size - 1)),
	}

	local box = StageRoom.new(layout, connections)
	if position then
		box:setPosition(position)
	end

	return box
end

---@param size number
---@param position Vec2?
---@return StageRoom
function StageRoom.newCircle(size, position)
	--- So size would be diameter?
	--- Radius = size/2
	---
	local radius = size / 2

	local middleIndex = math.floor((size + 1) / 2)
	local middlePosition = middleIndex - 1

	-- Circle centre in 0-based tile coordinates.
	-- For even sizes, the centre falls between tiles.
	local center = (size - 1) / 2

	local layout = {}

	for y = 1, size do
		local row = {}

		for x = 1, size do
			-- Convert table indices into 0-based tile coordinates
			local tileX = x - 1
			local tileY = y - 1

			local dx = tileX - center
			local dy = tileY - center

			local distance = math.sqrt(dx * dx + dy * dy)

			-- Outside the circle is empty.
			-- The outermost ring is wall.
			if distance > radius then
				row[x] = 0
			elseif distance >= radius - 1 then
				row[x] = 1
			else
				row[x] = 0
			end

			-- Horizontal doorways (left/right)
			if y == middleIndex and (x == 1 or x == size) then
				row[x] = 0
			end

			-- Vertical doorways (top/bottom)
			if x == middleIndex and (y == 1 or y == size) then
				row[x] = 0
			end
		end

		table.insert(layout, row)
	end

	--- Circumeference should land on the edge, so this should remain the same no?

	local connections = {
		StageRoomConnection.new(Vec2.RIGHT, Vec2.new(size - 1, middlePosition)),
		StageRoomConnection.new(Vec2.LEFT, Vec2.new(0, middlePosition)),
		StageRoomConnection.new(Vec2.UP, Vec2.new(middlePosition, 0)),
		StageRoomConnection.new(Vec2.DOWN, Vec2.new(middlePosition, size - 1)),
	}

	local circle = StageRoom.new(layout, connections)
	if position then
		circle:setPosition(position)
	end

	return circle
end

return StageRoom
