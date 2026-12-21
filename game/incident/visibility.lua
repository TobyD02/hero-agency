local class = require("core.class")
local Log = require("core.log")

--- Which rooms are shown: those a hero has entered, and dimly those next to them
---@class Visibility
---@field _layout Layout
---@field _revealed table<integer, boolean> The rooms a hero has entered
---@field _glimpsed table<integer, boolean> The rooms next to one of those, entered or not
local Visibility = class()

---@param layout Layout
---@return Visibility
function Visibility.new(layout)
	local self = { _layout = layout, _revealed = {}, _glimpsed = {} }
	return setmetatable(self, Visibility) --[[@as Visibility]]
end

--- Whether a hero has entered the room that a point given in tiles is in. Whoever is in any other
--- room is not shown, does nothing and cannot be picked out.
---@param self Visibility
---@param x number
---@param y number
---@return boolean
function Visibility:isRevealed(x, y)
	local room = self._layout:getRoom(math.floor(x + 0.5), math.floor(y + 0.5))
	return room ~= nil and self._revealed[room] == true
end

--- Whether the room at a point given in tiles can be walked into from a revealed one but has not
--- been entered, so only its walls and floor are shown
---@param self Visibility
---@param x number
---@param y number
---@return boolean
function Visibility:isGlimpsed(x, y)
	local room = self._layout:getRoom(math.floor(x + 0.5), math.floor(y + 0.5))
	return room ~= nil and self._glimpsed[room] == true and not self._revealed[room]
end

--- Reveals the rooms the heroes are in
---@param self Visibility
---@param heroes Unit[]
function Visibility:reveal(heroes)
	for _, hero in ipairs(heroes) do
		local x, y = hero:getPosition():xy()
		local room = self._layout:getRoom(math.floor(x + 0.5), math.floor(y + 0.5))

		if room and not self._revealed[room] then
			self._revealed[room] = true
			for neighbour in pairs(self._layout:getNeighbours(room)) do
				self._glimpsed[neighbour] = true
			end
			Log.debug("Room revealed", { room = room, by = hero:getName() })
		end
	end
end

return Visibility
