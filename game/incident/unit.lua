local class = require("core.class")
local Energy = require("game.incident.energy")
local Loadout = require("game.incident.loadout")
local Log = require("core.log")
local PatrolState = require("game.incident.patrol_state")
local SaveTask = require("game.incident.save_task")
local Tactics = require("game.incident.tactics")
local config = require("game.config.incident")
local Vec2 = require("core.math.vec2")
local Vitals = require("game.incident.vitals")
local Walk = require("game.incident.walk")

--- What a unit does by itself until told otherwise. The objective is saving civilians. Villains
--- only fight.
---@alias UnitPriority "fight"|"support"|"objective"

--- Something one unit did to another, for showing the player
---@class CombatEvent
---@field kind "hit"|"miss"|"blocked"|"heal"|"revive"
---@field by Unit
---@field target Unit
---@field ability string The name of the ability used
---@field amount number Health taken off or restored

--- A character in an incident. Positions are in tiles; whole numbers are tile centres.
---@class Unit
---@field _name string What the logs call it
---@field _position Vec2
---@field _character Character
---@field _vitals Vitals Its health, and first aid once down
---@field _cooldown number Seconds until the next attack
---@field _path Vec2[] Tiles still to step through, next one first
---@field _moveOrdered boolean Whether the path was ordered by the player
---@field _target Unit? The enemy the player ordered this unit to attack
---@field _tactics Tactics Its priority and list of actions
---@field _loadout Loadout
---@field _patient Unit? The friend this unit is supporting or on its way to
---@field _energy Energy Its Stamina and Focus
---@field _saveTask SaveTask The civilian this unit is saving or on its way to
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
		_vitals = Vitals.new(character.health, health or character.health),
		_cooldown = 0,
		_path = {},
		_moveOrdered = false,
		_loadout = Loadout.new(character.abilities),
		_strolling = false,
	}, Unit)
	self._energy = Energy.new(character, self._loadout)
	self._tactics = Tactics.new(self._loadout)
	self._saveTask = SaveTask.new(self --[[@as Unit]])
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
	return self._vitals:get()
end

---@param self Unit
---@return number
function Unit:getSight()
	return self._character.sight
end

--- Its abilities and which are in use
---@param self Unit
---@return Loadout
function Unit:getLoadout()
	return self._loadout
end

---@param self Unit
---@return number
function Unit:getMaxHealth()
	return self._vitals:getMost()
end

---@param self Unit
---@return Energy
function Unit:getEnergy()
	return self._energy
end

--- A unit with no health left is down and takes no further part
---@param self Unit
---@return boolean
function Unit:isAlive()
	return self._vitals:isUp()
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

--- Follows the path without stopping to fight, dropping any attack order
---@param self Unit
---@param path Vec2[]
function Unit:orderMove(path)
	self:follow(path)
	self._moveOrdered = true
	self._target = nil
	self._saveTask:drop()
end

--- Makes the unit attack and go after the target until it is down, finishing any step under way
--- first
---@param self Unit
---@param target Unit
function Unit:orderAttack(target)
	self:follow({})
	self._moveOrdered = false
	self._tactics:setPriority("fight")
	self._loadout:chooseAttack()
	self._patient = nil
	self._target = target
	self._saveTask:drop()
end

---@param self Unit
---@return UnitPriority
function Unit:getPriority()
	return self._tactics:getPriority()
end

---@param self Unit
---@param priority UnitPriority
---@return boolean
function Unit:can(priority)
	return self._tactics:can(priority)
end

--- Its list of actions
---@param self Unit
---@return Tactics
function Unit:getTactics()
	return self._tactics
end

--- Changes what the unit does, dropping any attack order. A move order carries on. A priority the
--- unit cannot take is ignored.
---@param self Unit
---@param priority UnitPriority
function Unit:setPriority(priority)
	if priority == self:getPriority() or not self:can(priority) then
		return
	end

	if not self:isUnderMoveOrder() then
		self:follow({})
	end
	self._tactics:setPriority(priority)
	self._patient = nil
	self._target = nil
	self._saveTask:drop()
end

--- Sends the unit to save a civilian, finishing any step under way first. Its priority is kept, to
--- go back to afterwards.
---@param self Unit
---@param civilian Civilian
function Unit:orderSave(civilian)
	-- Asking again must not stop it in its tracks
	if civilian == self._saveTask:get() then
		return
	end

	self:follow({})
	self._moveOrdered = false
	self._patient = nil
	self._target = nil
	self._saveTask:take(civilian)
end

--- Takes on saving a civilian without being ordered to, keeping what else it was doing
---@param self Unit
---@param civilian Civilian?
function Unit:setRescue(civilian)
	self._saveTask:take(civilian)
end

--- The civilian it is saving, until they are saved
---@param self Unit
---@return Civilian?
function Unit:getRescue()
	return self._saveTask:get()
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

--- Whether it is fighting with a defensive ability, which deals no damage. It can on the way to a
--- civilian, but not while saving one.
---@param self Unit
---@return boolean
function Unit:isGuarding()
	local saving = self:getRescue() ~= nil and self._path[1] == nil
	return self._tactics:lists("block") and not saving
end

--- The defensive ability it would block a hit with, if it is guarding and can pay for one
---@param self Unit
---@return CharacterAbility?
function Unit:getBlock()
	if self:isGuarding() then
		return self._energy:getUsable("fight", 1)
	end
end

--- The chance, from 0 to 1, that a hit on this unit misses
---@param self Unit
---@return number
function Unit:getAvoidChance()
	local chance = self._character.avoidChance
	local block = self:getBlock()
	return block and Loadout.guardedChance(chance, block) or chance
end

---@param self Unit
---@param amount number
function Unit:takeDamage(amount)
	local wasAlive = self:isAlive()
	self._vitals:damage(amount)
	if not self:isAlive() then
		self._saveTask:drop()
		-- Only the step under way is left, to be finished if it gets up
		self._path = { self._path[1] }
		self._moveOrdered = false
		self._target = nil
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
	return self._vitals:heal(amount)
end

--- Gives first aid to a unit that is down, which gets up on 1 health once it has had enough
---@param self Unit
---@param seconds number
---@return boolean revived
function Unit:tendDowned(seconds)
	local revived = self._vitals:tend(seconds)
	if revived then
		Log.info("Unit revived", { unit = self._name })
	end
	return revived
end

--- How far first aid has got with a unit that is down, from 0 to 1
---@param self Unit
---@return number
function Unit:getReviveProgress()
	return self._vitals:getReviveProgress()
end

--- Whether enough time has passed since its last attack to make another
---@param self Unit
---@return boolean
function Unit:isReady()
	return self._cooldown <= 0
end

--- Starts the wait after an attack
---@param self Unit
function Unit:startCooldown()
	self._cooldown = self._character.attackInterval
end

---@param self Unit
---@param dt number
function Unit:update(dt)
	self._energy:recover(dt)
	self._cooldown = math.max(0, self._cooldown - dt)
	local speed = self._character.speed
	if self._strolling then
		speed = speed * config.patrolSpeedShare
	end
	self._position = Walk.along(self._position, self._path, speed * dt)
end

return Unit
