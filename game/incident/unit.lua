local class = require("core.class")
local Vec2 = require("core.math.vec2")

--- A character in an incident. Positions are in tiles; whole numbers are tile centres.
---@class Unit
---@field _position Vec2
---@field _character Character
---@field _health number
---@field _cooldown number Seconds until the next attack
---@field _path Vec2[] Tiles still to step through, next one first
---@field _moveOrdered boolean Whether the path was ordered by the player
---@field _target Unit? The enemy the player ordered this unit to attack
local Unit = class()

---@param tile Vec2
---@param character Character
---@param health number? Full health if left out
---@return Unit
function Unit.new(tile, character, health)
	local x, y = tile:xy()
	local self = setmetatable({
		_position = Vec2.new(x, y),
		_character = character,
		_health = health or character.health,
		_cooldown = 0,
		_path = {},
		_moveOrdered = false,
	}, Unit)
	return self --[[@as Unit]]
end

---@param self Unit
---@return Vec2
function Unit:getPosition()
	return self._position
end

---@param self Unit
---@return number
function Unit:getHealth()
	return self._health
end

---@param self Unit
---@return number
function Unit:getSight()
	return self._character.sight
end

---@param self Unit
---@return number
function Unit:getMaxHealth()
	return self._character.health
end

--- A unit with no health left is down and takes no further part
---@param self Unit
---@return boolean
function Unit:isAlive()
	return self._health > 0
end

---@param self Unit
---@return Vec2[]
function Unit:getPath()
	return self._path
end

--- The tile a new path has to start from: the one being stepped onto, or else the one stood on
---@param self Unit
---@return Vec2
function Unit:getNextTile()
	return self._path[1] or self._position
end

--- The tile the unit will end up on
---@param self Unit
---@return Vec2
function Unit:getDestination()
	return self._path[#self._path] or self._position
end

--- Replaces the path with one leading on from getNextTile, so a step under way is finished first
---@param self Unit
---@param path Vec2[]
function Unit:follow(path)
	local newPath = { self._path[1] }
	for _, tile in ipairs(path) do
		table.insert(newPath, tile)
	end
	self._path = newPath
end

--- Follows the path without attacking on the way, dropping any attack order
---@param self Unit
---@param path Vec2[]
function Unit:orderMove(path)
	self:follow(path)
	self._moveOrdered = true
	self._target = nil
end

--- Makes the unit go after the target until it is down, finishing any step under way first
---@param self Unit
---@param target Unit
function Unit:orderAttack(target)
	self:follow({})
	self._moveOrdered = false
	self._target = target
end

---@param self Unit
---@return boolean
function Unit:isUnderMoveOrder()
	return self._moveOrdered and self._path[1] ~= nil
end

--- The enemy under an attack order, until it is down
---@param self Unit
---@return Unit?
function Unit:getOrderedTarget()
	if self._target and not self._target:isAlive() then
		self._target = nil
	end

	return self._target
end

---@param self Unit
---@param amount number
function Unit:takeDamage(amount)
	self._health = math.max(0, self._health - amount)
end

--- Hits the target if enough time has passed since the last attack. Reach is not checked.
---@param self Unit
---@param target Unit
function Unit:attack(target)
	if self._cooldown <= 0 then
		target:takeDamage(self._character.damage)
		self._cooldown = self._character.attackInterval
	end
end

---@param self Unit
---@param dt number
function Unit:update(dt)
	self._cooldown = math.max(0, self._cooldown - dt)
	local remaining = self._character.speed * dt

	while remaining > 0 and self._path[1] do
		local targetX, targetY = self._path[1]:xy()
		local x, y = self._position:xy()
		local dx, dy = targetX - x, targetY - y
		local length = math.sqrt(dx * dx + dy * dy)

		if length <= remaining then
			self._position = Vec2.new(targetX, targetY)
			table.remove(self._path, 1)
		else
			self._position = Vec2.new(x + dx / length * remaining, y + dy / length * remaining)
		end

		remaining = remaining - length
	end
end

return Unit
