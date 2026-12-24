local class = require("core.class")
local Log = require("core.log")
local Pathfinding = require("core.math.pathfinding")

--- Carrying out a unit's orders: setting about each in turn, and dropping those that are done or can
--- no longer be done. What a unit does under one each moment is for Behaviour.
---@class Obeying
---@field _freeTiles FreeTiles
---@field _navigator Navigator
---@field _pursuit Pursuit
local Obeying = class()

---@class OrderRules
---@field start fun(self: Obeying, unit: Unit, order: Order): boolean False if it cannot be done
---@field isOver fun(self: Obeying, unit: Unit, order: Order, enemies: Unit[]?): boolean Without the enemies it can see, one out of sight is not given up on

---@param freeTiles FreeTiles
---@param navigator Navigator
---@param pursuit Pursuit
---@return Obeying
function Obeying.new(freeTiles, navigator, pursuit)
	local self = { _freeTiles = freeTiles, _navigator = navigator, _pursuit = pursuit }
	return setmetatable(self, Obeying) --[[@as Obeying]]
end

--- Stops what the unit was doing, apart from a step under way
---@param unit Unit
local function stop(unit)
	unit:follow({})
	unit:abandon()
end

--- Whether there is anything a healer can still do for a friend, given time to cool down and get
--- Stamina back
---@param healer Unit
---@param friend Unit
---@return boolean
local function canTreat(healer, friend)
	if friend:isAlive() and friend:getHealth() >= friend:getMaxHealth() then
		return false
	end

	local ability = healer:getEnergy():getUsable("heal") or healer:getLoadout():getStaminaAbility("healing")
	return ability ~= nil and (not friend:isAlive() or ability.strength > 0)
end

---@type table<OrderKind, OrderRules>
local RULES = {
	move = {
		start = function(self, unit, order)
			local tile = order.tile --[[@as Vec2]]
			local freeTiles = self._freeTiles
			-- A tile chosen a while ago may have been taken since
			if order.queued and freeTiles:isTaken(tile, { unit }) then
				tile = freeTiles:around(tile, 1, { unit })[1]
				order.tile = tile
			end
			local path = tile and Pathfinding.find(unit:getNextTile(), tile, function(x, y)
				return freeTiles:isKnownFloor(x, y)
			end)
			if not path then
				return false
			end

			unit:follow(path)
			unit:setRescue(nil)
			unit:getChase():drop()
			return true
		end,
		isOver = function(_, unit)
			return unit:getPath()[1] == nil
		end,
	},
	attack = {
		start = function(_, unit, order)
			if not order.target:isAlive() then
				return false
			end
			stop(unit)
			return true
		end,
		isOver = function(self, unit, order, enemies)
			local target = order.target --[[@as Unit]]
			if not target:isAlive() then
				return true
			end
			local lost = enemies ~= nil and self._pursuit:isLost(unit, target, enemies)
			if lost then
				Log.debug("Target lost", { unit = unit:getName(), target = target:getName() })
			end
			return lost
		end,
	},
	save = {
		start = function(self, unit, order)
			local civilian = order.civilian --[[@as Civilian]]
			if civilian:isSaved() then
				return false
			end
			-- Asked to save the one it is saving already, it must not stop in its tracks
			if unit:getRescue() ~= civilian then
				if not self._navigator:walkingDistance(unit, civilian, math.huge) then
					return false
				end
				stop(unit)
				unit:setRescue(civilian)
			end
			return true
		end,
		isOver = function(_, unit, order)
			local civilian = order.civilian --[[@as Civilian]]
			-- One on auto who saves leaves this one to whoever has started on them
			local leaves = unit:isAuto() and unit:getTactics():lists("save") and civilian:isBeingSavedByOther(unit)
			return civilian:isSaved() or leaves
		end,
	},
	treat = {
		start = function(self, unit, order)
			local friend = order.friend --[[@as Unit]]
			if friend ~= unit and not self._navigator:walkingDistance(unit, friend, math.huge) then
				return false
			end
			stop(unit)
			return true
		end,
		isOver = function(_, unit, order)
			return not canTreat(unit, order.friend --[[@as Unit]])
		end,
	},
}

--- Is done with the order under way. One not on auto is left to wait where it is.
---@param unit Unit
local function finish(unit)
	local instructions = unit:getInstructions()
	local order = instructions:getCurrent() --[[@as Order]]
	instructions:finish()
	if not unit:isAuto() and order.kind ~= "move" then
		unit:follow({})
	end
	Log.debug("Order over", { unit = unit:getName(), order = order.kind })
end

--- Sets about the order under way, if that has yet to be done, dropping any that cannot be
---@param self Obeying
---@param unit Unit
function Obeying:begin(unit)
	local instructions = unit:getInstructions()
	local order = instructions:getCurrent()
	while order and not order.started do
		if RULES[order.kind].start(self, unit, order) then
			order.started = true
		else
			finish(unit)
		end
		order = instructions:getCurrent()
	end
end

--- Leaves the unit with an order there is still something to do about, or with none
---@param self Obeying
---@param unit Unit
---@param enemies Unit[] Those it can see
function Obeying:advance(unit, enemies)
	local instructions = unit:getInstructions()
	self:begin(unit)
	local order = instructions:getCurrent()
	while order and RULES[order.kind].isOver(self, unit, order, enemies) do
		finish(unit)
		self:begin(unit)
		order = instructions:getCurrent()
	end
end

return Obeying
