local class = require("core.class")
local Log = require("core.log")
local Pathfinding = require("core.math.pathfinding")

--- What the player tells the selected heroes to do
---@class Orders
---@field _freeTiles FreeTiles
---@field _selection Selection
---@field _visibility Visibility
local Orders = class()

---@param freeTiles FreeTiles
---@param selection Selection
---@param visibility Visibility
---@return Orders
function Orders.new(freeTiles, selection, visibility)
	local self = { _freeTiles = freeTiles, _selection = selection, _visibility = visibility }
	return setmetatable(self, Orders) --[[@as Orders]]
end

--- Orders the selected heroes to a tile and, when there are several, the free tiles around it.
--- Refused if the tile is undiscovered, a wall or one another unit in sight is bound for.
---@param self Orders
---@param tile Vec2
---@return boolean ordered Whether any hero was sent
function Orders:move(tile)
	local x, y = tile:xy()
	local selected = self._selection:get()
	if not self._freeTiles:isKnownFloor(x, y) or self._freeTiles:isTaken(tile, selected) then
		Log.debug("Move refused", { x = x, y = y })
		return false
	end

	---@param walkX number
	---@param walkY number
	---@return boolean
	local function isWalkable(walkX, walkY)
		return self._freeTiles:isKnownFloor(walkX, walkY)
	end

	local waiting = {}
	for _, hero in ipairs(selected) do
		if hero:isAlive() then
			table.insert(waiting, hero)
		end
	end

	local ordered = false

	-- Each tile goes to whichever hero is closest to it, so they cross each other less
	for _, destination in ipairs(self._freeTiles:around(tile, #waiting, selected)) do
		local destinationX, destinationY = destination:xy()
		local best, bestDistance = nil, math.huge

		for index, hero in ipairs(waiting) do
			local heroX, heroY = hero:getPosition():xy()
			local distance = (destinationX - heroX) ^ 2 + (destinationY - heroY) ^ 2
			if distance < bestDistance then
				best, bestDistance = index, distance
			end
		end

		local hero = table.remove(waiting, best) --[[@as Unit]]
		local path = Pathfinding.find(hero:getNextTile(), destination, isWalkable)

		if path then
			hero:orderMove(path)
			ordered = true
			Log.debug("Move ordered", { unit = hero:getName(), x = destinationX, y = destinationY })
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
function Orders:attack(villain)
	if not villain:isAlive() then
		return
	end

	for _, hero in ipairs(self._selection:get()) do
		if hero:isAlive() then
			hero:orderAttack(villain)
			Log.debug("Attack ordered", { unit = hero:getName(), target = villain:getName() })
		end
	end
end

--- Orders the selected heroes to save a civilian
---@param self Orders
---@param civilian Civilian
function Orders:save(civilian)
	if civilian:isSaved() then
		return
	end

	for _, hero in ipairs(self._selection:get()) do
		if hero:isAlive() then
			hero:orderSave(civilian)
			Log.debug("Save ordered", { unit = hero:getName(), civilian = civilian:getName() })
		end
	end
end

return Orders
