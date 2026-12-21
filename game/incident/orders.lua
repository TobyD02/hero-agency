local class = require("core.class")
local Log = require("core.log")
local Pathfinding = require("core.math.pathfinding")
local Vec2 = require("core.math.vec2")

--- What the player tells the selected heroes to do
---@class Orders
---@field _layout Layout
---@field _occupancy Occupancy
---@field _selection Selection
local Orders = class()

---@param layout Layout
---@param occupancy Occupancy
---@param selection Selection
---@return Orders
function Orders.new(layout, occupancy, selection)
	local self = { _layout = layout, _occupancy = occupancy, _selection = selection }
	return setmetatable(self, Orders) --[[@as Orders]]
end

--- Up to `count` free tiles, the nearest to `tile` by walking first, starting with itself
---@param self Orders
---@param tile Vec2
---@param count integer
---@return Vec2[]
function Orders:_freeTilesAround(tile, count)
	local free = {}
	local queue = { tile }
	local seen = {}
	local next = 1

	while queue[next] and #free < count do
		local current = queue[next] --[[@as Vec2]]
		local x, y = current:xy()
		next = next + 1

		if not self._occupancy:isTaken(current, self._selection:get()) then
			table.insert(free, current)
		end

		for _, step in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
			local stepX, stepY = x + step[1], y + step[2]
			local key = stepX .. "," .. stepY

			if not seen[key] and self._layout:isWalkable(stepX, stepY) and Vec2.new(stepX, stepY) ~= tile then
				seen[key] = true
				table.insert(queue, Vec2.new(stepX, stepY))
			end
		end
	end

	return free
end

--- Orders the selected heroes to a tile and, when there are several, the free tiles around it.
--- Refused if the tile is a wall or another unit is bound for it.
---@param self Orders
---@param tile Vec2
---@return boolean ordered Whether any hero was sent
function Orders:move(tile)
	local x, y = tile:xy()
	if not self._layout:isWalkable(x, y) or self._occupancy:isTaken(tile, self._selection:get()) then
		Log.debug("Move refused", { x = x, y = y })
		return false
	end

	---@param walkX number
	---@param walkY number
	---@return boolean
	local function isWalkable(walkX, walkY)
		return self._layout:isWalkable(walkX, walkY)
	end

	local waiting = {}
	for _, hero in ipairs(self._selection:get()) do
		if hero:isAlive() then
			table.insert(waiting, hero)
		end
	end

	local ordered = false

	-- Each tile goes to whichever hero is closest to it, so they cross each other less
	for _, destination in ipairs(self:_freeTilesAround(tile, #waiting)) do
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

--- Sets what the selected heroes do until told otherwise. Those who cannot do it carry on as before.
---@param self Orders
---@param priority UnitPriority
function Orders:setPriority(priority)
	for _, hero in ipairs(self._selection:get()) do
		if hero:isAlive() then
			hero:setPriority(priority)
			local message = hero:can(priority) and "Priority set" or "Priority refused"
			Log.debug(message, { unit = hero:getName(), priority = priority })
		end
	end
end

--- Changes which ability the selected hero uses for its job. Ignored with several selected, as
--- their abilities differ.
---@param self Orders
---@param id AbilityId
function Orders:chooseAbility(id)
	local selected = self._selection:get()
	local hero = #selected == 1 and selected[1]
	if hero and hero:getLoadout():choose(id) then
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
