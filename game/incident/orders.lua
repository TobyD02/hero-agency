local class = require("core.class")
local Log = require("core.log")

--- What the player tells the selected heroes to do
---@class Orders
---@field _freeTiles FreeTiles
---@field _obeying Obeying
---@field _selection Selection
---@field _visibility Visibility
local Orders = class()

---@param freeTiles FreeTiles
---@param obeying Obeying
---@param selection Selection
---@param visibility Visibility
---@return Orders
function Orders.new(freeTiles, obeying, selection, visibility)
	local self = { _freeTiles = freeTiles, _obeying = obeying, _selection = selection, _visibility = visibility }
	return setmetatable(self, Orders) --[[@as Orders]]
end

---@param self Orders
---@return Unit[] heroes The selected ones still up
function Orders:_standing()
	local standing = {}
	for _, hero in ipairs(self._selection:get()) do
		if hero:isAlive() then
			table.insert(standing, hero)
		end
	end

	return standing
end

--- Gives a hero an order, at once unless it goes behind another
---@param self Orders
---@param hero Unit
---@param order Order
---@param add boolean? Whether to queue it rather than replace what they have
---@return boolean given False if it could not be done
function Orders:_give(hero, order, add)
	local instructions = hero:getInstructions()
	if add then
		instructions:add(order)
	else
		instructions:replace(order)
	end
	self._obeying:begin(hero)

	for _, kept in ipairs(instructions:getAll()) do
		if kept == order then
			return true
		end
	end

	return false
end

--- Where a hero will be once any move queued for them is done
---@param hero Unit
---@return Vec2
local function placeAfter(hero)
	local orders = hero:getInstructions():getAll()
	for index = #orders, 1, -1 do
		if orders[index].tile then
			return orders[index].tile --[[@as Vec2]]
		end
	end

	return hero:getPosition()
end

--- Orders the selected heroes to a tile and, when there are several, the free tiles around it.
--- Refused if the tile is undiscovered or a wall, or, unless queued, one another unit in sight is
--- bound for.
---@param self Orders
---@param tile Vec2
---@param add boolean?
---@return boolean ordered Whether any hero was sent
function Orders:move(tile, add)
	local x, y = tile:xy()
	local selected = self._selection:get()
	if not self._freeTiles:isKnownFloor(x, y) or (not add and self._freeTiles:isTaken(tile, selected)) then
		Log.debug("Move refused", { x = x, y = y })
		return false
	end

	local waiting = self:_standing()
	local ordered = false

	-- Each tile goes to whichever hero is closest to it, so they cross each other less. Who is in the
	-- way when a queued move starts cannot be known yet, so it is seen to then.
	for _, destination in ipairs(self._freeTiles:around(tile, #waiting, selected, add)) do
		local destinationX, destinationY = destination:xy()
		local best, bestDistance = nil, math.huge

		for index, hero in ipairs(waiting) do
			local heroX, heroY = (add and placeAfter(hero) or hero:getPosition()):xy()
			local distance = (destinationX - heroX) ^ 2 + (destinationY - heroY) ^ 2
			if distance < bestDistance then
				best, bestDistance = index, distance
			end
		end

		local hero = table.remove(waiting, best) --[[@as Unit]]
		if self:_give(hero, { kind = "move", tile = destination }, add) then
			ordered = true
			Log.debug("Move ordered", { unit = hero:getName(), x = destinationX, y = destinationY, queued = add })
		end
	end

	return ordered
end

--- Has a hero under a move order stop short of a tile that turns out to have a villain on it, once
--- the villain is in sight
---@param self Orders
---@param heroes Unit[]
---@param villains Unit[]
function Orders:giveWay(heroes, villains)
	for _, hero in ipairs(heroes) do
		local path = hero:getPath()
		if hero:isUnderMoveOrder() and path[2] then
			for _, villain in ipairs(villains) do
				local there = villain:isAlive() and villain:getDestination() == hero:getDestination()
				if there and self._visibility:sees(villain) then
					table.remove(path)
					break
				end
			end
		end
	end
end

--- Sets the priority of one of a hero's actions, kept until told otherwise
---@param self Orders
---@param hero Unit
---@param action ActionId
---@param priority integer? Nil to turn it off
function Orders:setActionPriority(hero, action, priority)
	hero:setActionPriority(action, priority)
	-- A queued move left at the head of the queue starts now, even with time stopped
	self._obeying:begin(hero)
	Log.debug("Priority set", { unit = hero:getName(), action = action, priority = priority or "off" })
end

--- Sets what a hero does when attacked, leaving their orders as they are
---@param self Orders
---@param hero Unit
---@param reaction Reaction
function Orders:setReaction(hero, reaction)
	hero:getTactics():setReaction(reaction)
	Log.debug("Reaction set", { unit = hero:getName(), reaction = reaction })
end

--- Changes which ability a hero uses for its job
---@param self Orders
---@param hero Unit
---@param id AbilityId
function Orders:chooseAbility(hero, id)
	if hero:getLoadout():choose(id) then
		Log.debug("Ability chosen", { unit = hero:getName(), ability = id })
	end
end

--- Orders the selected heroes to attack a villain
---@param self Orders
---@param villain Unit
---@param add boolean?
function Orders:attack(villain, add)
	if not villain:isAlive() then
		return
	end

	for _, hero in ipairs(self:_standing()) do
		self:_give(hero, { kind = "attack", target = villain }, add)
		Log.debug("Attack ordered", { unit = hero:getName(), target = villain:getName(), queued = add })
	end
end

--- Orders the selected heroes to save a civilian
---@param self Orders
---@param civilian Civilian
---@param add boolean?
function Orders:save(civilian, add)
	if civilian:isSaved() then
		return
	end

	for _, hero in ipairs(self:_standing()) do
		self:_give(hero, { kind = "save", civilian = civilian }, add)
		Log.debug("Save ordered", { unit = hero:getName(), civilian = civilian:getName(), queued = add })
	end
end

--- Orders the selected heroes to treat a friend, who may be down, or themselves
---@param self Orders
---@param friend Unit
---@param add boolean?
function Orders:treat(friend, add)
	for _, hero in ipairs(self:_standing()) do
		self:_give(hero, { kind = "treat", friend = friend }, add)
		Log.debug("Treat ordered", { unit = hero:getName(), friend = friend:getName(), queued = add })
	end
end

--- Turns Auto for a hero, or for the selected ones: off if any of them has it on, or else on
---@param self Orders
---@param hero Unit?
function Orders:toggleAuto(hero)
	local heroes = hero and { hero } or self._selection:get()
	local auto = true
	for _, each in ipairs(heroes) do
		auto = auto and not each:isAuto()
	end

	for _, each in ipairs(heroes) do
		each:setAuto(auto)
		Log.debug("Auto set", { unit = each:getName(), auto = auto })
	end
end

return Orders
