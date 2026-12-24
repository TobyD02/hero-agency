local class = require("core.class")

---@alias OrderKind "move"|"attack"|"save"|"treat"

--- One thing the player has told a unit to do. It has what its kind is done to.
---@class Order
---@field kind OrderKind
---@field tile Vec2? For a move
---@field target Unit? For an attack
---@field civilian Civilian? For a save
---@field friend Unit? For a treat
---@field queued boolean? Whether it was added to the queue rather than replacing it
---@field started boolean? Whether the unit has set about it

--- What the player has told a unit: whether it may act by itself, the order under way and those
--- queued after it
---@class Instructions
---@field _auto boolean
---@field _orders Order[] The one under way first
local Instructions = class()

---@return Instructions
function Instructions.new()
	return setmetatable({ _auto = true, _orders = {} }, Instructions) --[[@as Instructions]]
end

--- Whether it acts by itself when it has no order
---@param self Instructions
---@return boolean
function Instructions:isAuto()
	return self._auto
end

---@param self Instructions
---@param auto boolean
function Instructions:setAuto(auto)
	self._auto = auto
end

--- The order under way, or about to be
---@param self Instructions
---@return Order?
function Instructions:getCurrent()
	return self._orders[1]
end

--- The order under way and then those queued
---@param self Instructions
---@return Order[]
function Instructions:getAll()
	return self._orders
end

--- Puts an order in place of the one under way and the queue
---@param self Instructions
---@param order Order
function Instructions:replace(order)
	self._orders = { order }
end

--- Puts an order at the end of the queue
---@param self Instructions
---@param order Order
function Instructions:add(order)
	order.queued = true
	table.insert(self._orders, order)
end

--- Is done with the order under way, so the next is
---@param self Instructions
function Instructions:finish()
	table.remove(self._orders, 1)
end

--- Drops every order but the moves
---@param self Instructions
function Instructions:keepMoves()
	for index = #self._orders, 1, -1 do
		if self._orders[index].kind ~= "move" then
			table.remove(self._orders, index)
		end
	end
end

---@param self Instructions
function Instructions:clear()
	self._orders = {}
end

return Instructions
