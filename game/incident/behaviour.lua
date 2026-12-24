local Attack = require("game.incident.attack")
local class = require("core.class")
local Log = require("core.log")

--- One thing a unit can be doing. Another is another of these, listed in content/tactics.lua.
---@class Action
---@field actsOnTheWay boolean? Whether, on the way to its target, the unit does what it can in passing
---@field choose fun(self: Action, unit: Unit, friends: Unit[], enemies: Unit[], inPassing: boolean?): any What there is to do it to, if anything. In passing means without leaving its path.
---@field perform fun(self: Action, unit: Unit, target: any, friends: Unit[], enemies: Unit[], dt: number): CombatEvent?, Unit?

--- Chooses what a unit does each moment: the first action in its list with something to do, after
--- any order. What it takes is noted on the unit, which blocks only while doing that.
---@class Behaviour
---@field _actions table<ActionId, Action>
---@field _navigator Navigator
---@field _follow Healing Finds whom a supporting unit with nothing to do stays near
---@field _patrol Patrol
---@field _taunts Taunts
---@field _pursuit Pursuit
---@field _sneaking Sneaking
---@field _reacting Reacting
---@field _obeying Obeying
---@field _random fun(): number Decides whether attacks are avoided
---@field _makingRoom MakingRoom
local Behaviour = class()

--- Those that take a moment, and so interrupt nothing
---@type table<ActionId, boolean>
local MOMENTARY = { support = true }

--- Those a unit sneaks on the way to
---@type table<ActionId, boolean>
local GOING = { explore = true, save = true }

---@param actions table<ActionId, Action>
---@param navigator Navigator
---@param follow Healing
---@param patrol Patrol
---@param taunts Taunts
---@param pursuit Pursuit
---@param sneaking Sneaking
---@param reacting Reacting
---@param obeying Obeying
---@param random fun(): number From 0 up to 1, as math.random gives
---@param makingRoom MakingRoom
---@return Behaviour
function Behaviour.new(
	actions,
	navigator,
	follow,
	patrol,
	taunts,
	pursuit,
	sneaking,
	reacting,
	obeying,
	random,
	makingRoom
)
	local self = {
		_actions = actions,
		_navigator = navigator,
		_follow = follow,
		_patrol = patrol,
		_taunts = taunts,
		_pursuit = pursuit,
		_sneaking = sneaking,
		_reacting = reacting,
		_obeying = obeying,
		_random = random,
		_makingRoom = makingRoom,
	}
	return setmetatable(self, Behaviour) --[[@as Behaviour]]
end

--- What a unit can do without leaving its path: the first in its list with something in reach
---@param self Behaviour
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@param dt number
---@param fleeing boolean? Whether it is running away, and so attacks nobody
---@return CombatEvent? event
function Behaviour:_actInPassing(unit, friends, enemies, dt, fleeing)
	if not unit:isAuto() then
		return
	end

	for _, id in ipairs(unit:getTactics():getActions(unit:isReady())) do
		local action = self._actions[id] --[[@as Action]]
		-- One who has not been noticed does not give themselves away in passing
		local passes = not (id == "attack" and (fleeing or unit:getCover():isHidden()))
		local target = passes and action:choose(unit, friends, enemies, true)
		if target then
			unit:setDoing(id)
			local event = action:perform(unit, target, friends, enemies, dt)
			return event
		end
	end

	unit:setPatient(nil)
end

--- Attacks an enemy that is in the way, whatever its priorities
---@param self Behaviour
---@param unit Unit
---@param blocker Unit?
---@return CombatEvent? event
function Behaviour:_breakThrough(unit, blocker)
	-- One it has not noticed it can only wait for
	local unnoticed = blocker and blocker:getAttributes():isSneaking() and not unit:getChase():sees(blocker)
	if not blocker or unnoticed or not self._navigator:inReach(unit, blocker) then
		return
	end

	return Attack.make(unit, blocker, self._random)
end

--- What a unit does with nothing in its list to do: a supporting one stays near a friend, and any
--- other patrols
---@param self Behaviour
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@param dt number
---@return CombatEvent? event
function Behaviour:_wait(unit, friends, enemies, dt)
	unit:setPatient(nil)
	if not unit:isAuto() then
		return
	end

	-- One who has just made room does not go straight back
	local settled = self._makingRoom:isHeld(unit)
	if unit:getTactics():isHoldingBack() then
		local friend = self._follow:nearestToFollow(unit, friends)
		local follows = friend and not settled and not unit:getPath()[1]
		if follows and not self._navigator:inReach(unit, friend --[[@as Unit]]) then
			return self:_breakThrough(unit, self._navigator:stepTowards(unit, friend --[[@as Unit]]))
		end
	elseif unit:getPath()[1] then
		return self:_actInPassing(unit, friends, enemies, dt)
	elseif not settled then
		self._patrol:walk(unit, dt)
		self._sneaking:start(unit)
	end
end

--- The action each kind of order puts ahead of everything. A move is not among them: a unit under one
--- only acts in passing.
---@type table<OrderKind, ActionId>
local ORDERED = { attack = "attack", save = "save", treat = "treat" }

--- A unit's list, with any order, or else a taunt it is under, put at the top of it. One not on
--- auto has no list, only its order.
---@param unit Unit
---@param taunted boolean
---@return ActionId[]
local function actionsOf(unit, taunted)
	local tactics = unit:getTactics()
	local auto = unit:isAuto()
	local actions = auto and tactics:getActions(unit:isReady()) or {}
	local order = unit:getInstructions():getCurrent()
	local first = order and ORDERED[order.kind] or auto and taunted and "attack"
	if not first then
		return actions
	end

	for index = #actions, 1, -1 do
		if actions[index] == first then
			table.remove(actions, index)
		end
	end
	table.insert(actions, 1, first)
	-- Taking turns, it still blocks while waiting to hit the one it was sent after
	if first == "attack" and tactics:takesTurns() and not unit:isReady() then
		table.insert(actions, 1, "block")
	end

	return actions
end

--- A unit taking turns that has just attacked is guarding straight away, not from its next moment
---@param self Behaviour
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
function Behaviour:_guardAfterAttack(unit, friends, enemies)
	if unit:getDoing() == "attack" and unit:getTactics():takesTurns() and not unit:isReady() then
		local block = self._actions.block --[[@as Action]]
		if block:choose(unit, friends, enemies) then
			unit:setDoing("block")
		end
	end
end

--- Takes an action that has something to do
---@param self Behaviour
---@param unit Unit
---@param id ActionId
---@param target any What the action chose
---@param friends Unit[]
---@param enemies Unit[]
---@param dt number
---@return CombatEvent? event
function Behaviour:_take(unit, id, target, friends, enemies, dt)
	local action = self._actions[id] --[[@as Action]]
	unit:setDoing(id)
	if id ~= "revive" and id ~= "heal" and id ~= "treat" and not MOMENTARY[id] then
		unit:setPatient(nil)
	end
	-- Leaving a civilian it chose for itself to do something else loses the save
	if id ~= "save" and not MOMENTARY[id] and not unit:hasSaveOrder() then
		unit:setRescue(nil)
	end

	local event, blocker
	if action.actsOnTheWay and unit:getPath()[1] then
		event = self:_actInPassing(unit, friends, enemies, dt)
	else
		event, blocker = action:perform(unit, target, friends, enemies, dt)
		event = event or self:_breakThrough(unit, blocker)
	end
	if GOING[id] then
		self._sneaking:start(unit)
	end

	return event
end

--- Gives up a taunt or a chase once there is nothing left to go on: its object is out of sight, and
--- has been looked for where they were last seen
---@param self Behaviour
---@param unit Unit
---@param enemies Unit[] Those it can see
function Behaviour:_loseSight(unit, enemies)
	local taunter = self._taunts:getTaunter(unit)
	if taunter and self._pursuit:isLost(unit, taunter, enemies) then
		self._taunts:remove(unit)
	end

	local quarry = unit:getChase():getQuarry()
	if quarry and self._pursuit:isLost(unit, quarry, enemies) then
		unit:getChase():drop()
		Log.debug("Chase given up", { unit = unit:getName(), target = quarry:getName() })
	end
end

--- Goes for whoever attacked it last, ahead of its priorities, unless they already have it
--- attacking or blocking
---@param self Behaviour
---@param unit Unit
---@param attacker Unit
---@param friends Unit[]
---@param enemies Unit[]
---@param dt number
---@return CombatEvent? event
function Behaviour:_fightBack(unit, attacker, friends, enemies, dt)
	for _, id in ipairs(actionsOf(unit, false)) do
		local action = self._actions[id] --[[@as Action]]
		local target = action:choose(unit, friends, enemies)
		if target then
			-- A taunt or buff takes only a moment, so there is no need to pass over it
			if MOMENTARY[id] then
				return self:_take(unit, id, target, friends, enemies, dt)
			elseif id == "attack" or id == "block" then
				self._reacting:note(unit, nil)
				return self:_take(unit, id, target, friends, enemies, dt)
			end
			break
		end
	end

	self._reacting:note(unit, "fight")
	return self:_take(unit, "attack", attacker, friends, enemies, dt)
end

--- What a unit does with no order to move: it reacts to being attacked, or else goes by its list
---@param self Behaviour
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@param dt number
---@return CombatEvent? event
function Behaviour:_react(unit, friends, enemies, dt)
	local reaction, attacker = self._reacting:against(unit)
	if reaction == "flee" and self._reacting:flee(unit, friends, enemies) then
		self._reacting:note(unit, "flee")
		local event = self:_actInPassing(unit, friends, enemies, dt, true)
		self._sneaking:start(unit)
		return event
	end

	local foe = reaction == "fight" and attacker or nil
	if foe and foe:isAlive() and (self._pursuit.isAmong(enemies, foe) or unit:getChase():lastSeen(foe)) then
		return self:_fightBack(unit, foe, friends, enemies, dt)
	end

	self._reacting:note(unit, nil)
	return self:_choose(unit, friends, enemies, dt, reaction == "flee")
end

--- What a unit does by itself or under an order. Under a move order it only acts in passing, on what
--- is next to it. Other orders come before its list.
---@param self Behaviour
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[] Those it can see
---@param dt number
---@return CombatEvent? event What it did to another unit or itself, if anything
function Behaviour:act(unit, friends, enemies, dt)
	if not unit:isAlive() then
		return
	end

	self._obeying:advance(unit, enemies)
	self:_loseSight(unit, enemies)
	unit:setDoing(nil)
	local event
	if unit:isUnderMoveOrder() then
		self._reacting:note(unit, nil)
		event = self:_actInPassing(unit, friends, enemies, dt)
		self._sneaking:start(unit)
	else
		event = self:_react(unit, friends, enemies, dt)
	end
	self:_guardAfterAttack(unit, friends, enemies)

	return event
end

--- Goes by a unit's list
---@param self Behaviour
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@param dt number
---@param wary boolean Whether it would flee what is attacking it, and so goes after nobody, though it hits one next to it
---@return CombatEvent? event
function Behaviour:_choose(unit, friends, enemies, dt, wary)
	for _, id in ipairs(actionsOf(unit, self._taunts:getTaunter(unit) ~= nil)) do
		local action = self._actions[id] --[[@as Action]]
		local target = action:choose(unit, friends, enemies, wary and id == "attack")
		if target then
			return self:_take(unit, id, target, friends, enemies, dt)
		end
	end

	return self:_wait(unit, friends, enemies, dt)
end

return Behaviour
