local Attributes = require("game.incident.attributes")
local Chase = require("game.incident.chase")
local class = require("core.class")
local Cover = require("game.incident.cover")
local Energy = require("game.incident.energy")
local Instructions = require("game.incident.instructions")
local Loadout = require("game.incident.loadout")
local Log = require("core.log")
local SaveTask = require("game.incident.save_task")
local Tactics = require("game.incident.tactics")
local Vec2 = require("core.math.vec2")
local Vitals = require("game.incident.vitals")
local Walk = require("game.incident.walk")

--- A character in an incident. Positions are in tiles; whole numbers are tile centres.
---@class Unit
---@field _name string What the logs call it
---@field _position Vec2
---@field _attributes Attributes What it is like, buffs counted
---@field _vitals Vitals Its health, and first aid once down
---@field _path Vec2[] Tiles still to step through, next one first
---@field _doing ActionId? The action it took last
---@field _instructions Instructions What the player has told it
---@field _tactics Tactics The priority of each of its actions
---@field _loadout Loadout
---@field _patient Unit? The friend this unit is supporting or on its way to
---@field _energy Energy Its Stamina, Focus and cooldowns
---@field _saveTask SaveTask The civilian this unit is saving or on its way to
---@field _chase Chase The enemy it is after, and what its team remembers
---@field _cover Cover What enemy teams know of it
---@field _patrol PatrolTeam? Those it patrols with. Without any it does not patrol.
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
		_attributes = Attributes.new(character),
		_vitals = Vitals.new(character.health, health or character.health, name or "unit"),
		_path = {},
		_instructions = Instructions.new(),
		_loadout = Loadout.new(character.abilities, character.attack, character.support),
		_strolling = false,
		_chase = Chase.new(),
	}, Unit)
	self._cover = Cover.new(self._attributes)
	self._energy = Energy.new(character, self._loadout, self._attributes)
	self._tactics = Tactics.new(self._loadout, character.priorities, character.reaction)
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
---@return Attributes
function Unit:getAttributes()
	return self._attributes
end

---@param self Unit
---@return Chase
function Unit:getChase()
	return self._chase
end

---@param self Unit
---@return Cover
function Unit:getCover()
	return self._cover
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

--- Makes the unit one of a team that patrols a room
---@param self Unit
---@param team PatrolTeam
function Unit:setPatrol(team)
	self._patrol = team
end

---@param self Unit
---@return PatrolTeam?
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

--- Forgets what it was doing and whom it was after, leaving its orders and its path
---@param self Unit
function Unit:abandon()
	self._patient = nil
	self._saveTask:drop()
	self._chase:drop()
end

---@param self Unit
---@return Instructions
function Unit:getInstructions()
	return self._instructions
end

--- Whether it acts by itself when it has no order
---@param self Unit
---@return boolean
function Unit:isAuto()
	return self._instructions:isAuto()
end

--- Turned off, it stops at once what it was doing by itself, finishing any step under way. Its
--- orders are left as they are either way.
---@param self Unit
---@param auto boolean
function Unit:setAuto(auto)
	self._instructions:setAuto(auto)
	if auto then
		return
	end

	local order = self._instructions:getCurrent()
	self._patient = nil
	self._chase:drop()
	if not order or order.kind ~= "save" then
		self._saveTask:drop()
	end
	if not order then
		self:follow({})
		self._doing = nil
	end
end

--- Its priorities and list of actions
---@param self Unit
---@return Tactics
function Unit:getTactics()
	return self._tactics
end

--- Changes an action's priority, dropping every order but a move, which carries on
---@param self Unit
---@param action ActionId
---@param priority integer? Nil to turn it off
function Unit:setActionPriority(action, priority)
	if priority == self._tactics:get(action) then
		return
	end

	if not self:isUnderMoveOrder() then
		self:follow({})
	end
	self._tactics:set(action, priority)
	self._doing = nil
	self._instructions:keepMoves()
	self:abandon()
end

--- The action it took last, which is nil when it had nothing to do
---@param self Unit
---@return ActionId?
function Unit:getDoing()
	return self._doing
end

---@param self Unit
---@param action ActionId?
function Unit:setDoing(action)
	self._doing = action
end

--- Takes on saving a civilian, or with nil leaves off, keeping what else it was doing
---@param self Unit
---@param civilian Civilian?
function Unit:setRescue(civilian)
	self._saveTask:take(civilian)
end

--- Whether it is saving a civilian because it was told to
---@param self Unit
---@return boolean
function Unit:hasSaveOrder()
	local order = self._instructions:getCurrent()
	return order ~= nil and order.kind == "save" and not order.civilian:isSaved()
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
	local order = self._instructions:getCurrent()
	return order ~= nil and order.kind == "move" and self._path[1] ~= nil
end

--- The enemy under an attack order, until it is down
---@param self Unit
---@return Unit?
function Unit:getOrderedTarget()
	local order = self._instructions:getCurrent()
	if order and order.kind == "attack" and order.target:isAlive() then
		return order.target
	end
end

--- Whether it is blocking, and so deals no damage
---@param self Unit
---@return boolean
function Unit:isGuarding()
	return self:isAlive() and self._doing == "block"
end

--- The defensive ability it would block a hit with, if it is guarding and can pay for one
---@param self Unit
---@return CharacterAbility?
function Unit:getBlock()
	if self:isGuarding() then
		return self._energy:getReady("block")
	end
end

--- The chance, from 0 to 1, that a hit on this unit misses
---@param self Unit
---@return number
function Unit:getAvoidChance()
	local chance = self._attributes:getAvoidChance()
	local block = self:getBlock()
	return block and Loadout.guardedChance(chance, block) or chance
end

---@param self Unit
---@param amount number
function Unit:takeDamage(amount)
	self._vitals:damage(amount)
	if not self:isAlive() then
		self._saveTask:drop()
		-- Only the step under way is left, which it finishes falling
		self._path = { self._path[1] }
		self._instructions:clear()
		self._doing = nil
		self._chase:drop()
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
---@return boolean revived
function Unit:tendDowned()
	return self._vitals:tend()
end

--- How far first aid has got with a unit that is down, from 0 to 1
---@param self Unit
---@return number
function Unit:getReviveProgress()
	return self._vitals:getReviveProgress()
end

--- Whether its attack has cooled down, whether or not it can pay for another
---@param self Unit
---@return boolean
function Unit:isReady()
	return self._energy:isCooled("attack")
end

--- Gets Stamina back and walks on. One that is down only finishes the step it was on, so that it lies
--- on a tile and can be got to.
---@param self Unit
---@param dt number
function Unit:update(dt)
	if self:isAlive() then
		self._energy:recover(dt * self._attributes:getRecoveryScale())
		self._energy:cool(dt)
	end
	self._position = Walk.along(self._position, self._path, self._attributes:getSpeed(self._strolling) * dt)
end

return Unit
