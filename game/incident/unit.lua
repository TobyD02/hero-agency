local class = require("core.class")
local Log = require("core.log")
local PatrolState = require("game.incident.patrol_state")
local config = require("game.config.incident")
local Vec2 = require("core.math.vec2")

--- What a unit is doing until told otherwise. Villains only attack.
---@alias UnitAction "attack"|"block"|"heal"

--- Something one unit did to another, for showing the player
---@class CombatEvent
---@field kind "hit"|"miss"|"blocked"|"heal"
---@field by Unit
---@field target Unit
---@field ability string The name of the ability used
---@field amount number Health taken off or restored

--- A character in an incident. Positions are in tiles; whole numbers are tile centres.
---@class Unit
---@field _name string What the logs call it
---@field _position Vec2
---@field _character Character
---@field _health number
---@field _cooldown number Seconds until the next attack
---@field _path Vec2[] Tiles still to step through, next one first
---@field _moveOrdered boolean Whether the path was ordered by the player
---@field _target Unit? The enemy the player ordered this unit to attack
---@field _action UnitAction
---@field _patient Unit? The friend this unit is healing or on its way to heal
---@field _rescue Civilian? The civilian the player ordered this unit to save
---@field _patrol PatrolState? Without one it does not patrol
---@field _strolling boolean Whether the path is a step of its patrol, taken at a slower pace
local Unit = class()

---@param tile Vec2
---@param character Character
---@param health number? Full health if left out
---@param name string? What the logs call it
---@return Unit
function Unit.new(tile, character, health, name)
	local x, y = tile:xy()
	local self = setmetatable({
		_name = name or "unit",
		_position = Vec2.new(x, y),
		_character = character,
		_health = health or character.health,
		_cooldown = 0,
		_path = {},
		_moveOrdered = false,
		_action = "attack",
		_strolling = false,
	}, Unit)
	return self --[[@as Unit]]
end

---@param self Unit
---@return string
function Unit:getName()
	return self._name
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

--- The name of the ability it heals with
---@param self Unit
---@return string
function Unit:getHealName()
	return self._character.healName or ""
end

--- Health a second this unit restores when healing
---@param self Unit
---@return number
function Unit:getHealRate()
	return self._character.healRate or 0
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
	self._strolling = false
end

--- Makes the unit patrol a room, setting off after a first rest
---@param self Unit
---@param room integer
---@param rest number Seconds
function Unit:setHome(room, rest)
	self._patrol = PatrolState.new(room, rest)
end

---@param self Unit
---@return PatrolState? patrol Nil if it has no home
function Unit:getPatrol()
	return self._patrol
end

--- Takes one step of a patrol, more slowly than it would otherwise walk
---@param self Unit
---@param tile Vec2 Next to the unit
function Unit:stroll(tile)
	self:follow({ tile })
	self._strolling = true
end

--- Follows the path without attacking on the way, dropping any attack order
---@param self Unit
---@param path Vec2[]
function Unit:orderMove(path)
	self:follow(path)
	self._moveOrdered = true
	self._target = nil
	self:_dropRescue()
end

--- Makes the unit attack and go after the target until it is down, finishing any step under way
--- first
---@param self Unit
---@param target Unit
function Unit:orderAttack(target)
	self:follow({})
	self._moveOrdered = false
	self._action = "attack"
	self._patient = nil
	self._target = target
	self:_dropRescue()
end

---@param self Unit
---@return UnitAction
function Unit:getAction()
	return self._action
end

--- Whether its abilities allow an action. Anyone can attack.
---@param self Unit
---@param action UnitAction
---@return boolean
function Unit:can(action)
	if action == "block" then
		return self._character.guardedAvoidChance ~= nil
	elseif action == "heal" then
		return self._character.healRate ~= nil
	end

	return true
end

--- Changes what the unit does, dropping any attack order. A move order carries on. An action the
--- unit cannot do is ignored.
---@param self Unit
---@param action UnitAction
function Unit:setAction(action)
	if action == self._action or not self:can(action) then
		return
	end

	if not self:isUnderMoveOrder() then
		self:follow({})
	end
	self._action = action
	self._patient = nil
	self._target = nil
	self:_dropRescue()
end

--- Sends the unit to save a civilian, finishing any step under way first. Its action is kept, to go
--- back to afterwards.
---@param self Unit
---@param civilian Civilian
function Unit:orderSave(civilian)
	-- Asking again must not restart a save under way
	if civilian == self._rescue then
		return
	end

	self:_dropRescue()
	self:follow({})
	self._moveOrdered = false
	self._patient = nil
	self._target = nil
	self._rescue = civilian
end

--- The civilian under a save order, until they are saved
---@param self Unit
---@return Civilian?
function Unit:getRescue()
	if self._rescue and self._rescue:isSaved() then
		self._rescue = nil
	end

	return self._rescue
end

---@param self Unit
function Unit:_dropRescue()
	if self._rescue then
		self._rescue:release(self)
		self._rescue = nil
	end
end

---@param self Unit
---@return Unit?
function Unit:getPatient()
	return self._patient
end

---@param self Unit
---@param patient Unit?
function Unit:setPatient(patient)
	if patient and patient ~= self._patient then
		Log.debug("Healing", { by = self._name, patient = patient:getName() })
	end
	self._patient = patient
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

--- The chance, from 0 to 1, that a hit on this unit misses
---@param self Unit
---@return number
function Unit:getAvoidChance()
	local guarded = self._action == "block" and self._character.guardedAvoidChance
	return guarded or self._character.avoidChance
end

---@param self Unit
---@param amount number
function Unit:takeDamage(amount)
	local wasAlive = self:isAlive()
	self._health = math.max(0, self._health - amount)
	if not self:isAlive() then
		self:_dropRescue()
		if wasAlive then
			Log.info("Unit down", { unit = self._name })
		end
	end
end

--- Restores health, up to the most the unit can have. A unit that is down stays down.
---@param self Unit
---@param amount number
---@return number restored
function Unit:heal(amount)
	if not self:isAlive() then
		return 0
	end

	local before = self._health
	self._health = math.min(self._character.health, before + amount)
	return self._health - before
end

--- Attacks the target if enough time has passed since the last attack. The target may avoid it.
--- Reach is not checked.
---@param self Unit
---@param target Unit
---@param random fun(): number From 0 up to 1, as math.random gives
---@return CombatEvent? event Nil if it is too soon to attack
function Unit:attack(target, random)
	if self._cooldown > 0 then
		return
	end

	local before = target:getHealth()
	local avoided = random() < target:getAvoidChance()
	local kind = "hit"
	if avoided then
		kind = target:getAction() == "block" and "blocked" or "miss"
	else
		target:takeDamage(self._character.damage)
	end
	local data = { by = self._name, target = target:getName(), targetHealth = target:getHealth() }
	Log.debug(avoided and "Attack avoided" or "Attack", data)
	self._cooldown = self._character.attackInterval

	local amount = before - target:getHealth()
	return { kind = kind, by = self, target = target, ability = self._character.attackName, amount = amount }
end

---@param self Unit
---@param dt number
function Unit:update(dt)
	self._cooldown = math.max(0, self._cooldown - dt)
	local speed = self._character.speed
	if self._strolling then
		speed = speed * config.patrolSpeedShare
	end
	local remaining = speed * dt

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
