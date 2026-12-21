local class = require("core.class")
local Log = require("core.log")
local Vec2 = require("core.math.vec2")

--- The heroes that orders go to
---@class Selection
---@field _heroes Unit[] All those that can be picked
---@field _selected Unit[]
local Selection = class()

---@param units Unit[]
---@return string[]
local function namesOf(units)
	local names = {}
	for index, unit in ipairs(units) do
		names[index] = unit:getName()
	end
	return names
end

--- Starts with nobody selected
---@param heroes Unit[]
---@return Selection
function Selection.new(heroes)
	return setmetatable({ _heroes = heroes, _selected = {} }, Selection) --[[@as Selection]]
end

---@param self Selection
---@return Unit[]
function Selection:get()
	return self._selected
end

--- The middle of the area the selected heroes are spread over, in tiles
---@param self Selection
---@return Vec2? centre Nil with none selected
function Selection:getCentre()
	local left, top, right, bottom = math.huge, math.huge, -math.huge, -math.huge
	for _, hero in ipairs(self._selected) do
		local x, y = hero:getPosition():xy()
		left, top = math.min(left, x), math.min(top, y)
		right, bottom = math.max(right, x), math.max(bottom, y)
	end

	if #self._selected > 0 then
		return Vec2.new((left + right) / 2, (top + bottom) / 2)
	end
end

---@param self Selection
---@param hero Unit
---@return boolean
function Selection:contains(hero)
	for _, selected in ipairs(self._selected) do
		if selected == hero then
			return true
		end
	end

	return false
end

---@param self Selection
---@param hero Unit
function Selection:select(hero)
	self._selected = { hero }
	self:_log()
end

---@param self Selection
function Selection:_log()
	Log.debug("Selection", namesOf(self._selected))
end

---@param self Selection
function Selection:clear()
	self._selected = {}
	self:_log()
end

--- Selects every hero still up, or none if they are all selected already
---@param self Selection
function Selection:toggleAll()
	local standing = {}
	for _, hero in ipairs(self._heroes) do
		if hero:isAlive() then
			table.insert(standing, hero)
		end
	end

	-- Only heroes still up are ever selected, so the same number means the same heroes
	if #self._selected == #standing then
		self:clear()
		return
	end

	self._selected = standing
	self:_log()
end

--- Adds a hero who is still up to the selection, or takes them out of it
---@param self Selection
---@param hero Unit
function Selection:toggle(hero)
	for index, selected in ipairs(self._selected) do
		if selected == hero then
			table.remove(self._selected, index)
			self:_log()
			return
		end
	end

	if hero:isAlive() then
		table.insert(self._selected, hero)
		self:_log()
	end
end

--- Selects the heroes still up inside a box, given in tiles by two opposite corners. A box with
--- none in it leaves the selection as it was.
---@param self Selection
---@param x number
---@param y number
---@param otherX number
---@param otherY number
function Selection:selectWithin(x, y, otherX, otherY)
	local found = {}

	for _, hero in ipairs(self._heroes) do
		local heroX, heroY = hero:getPosition():xy()
		local inside = heroX >= math.min(x, otherX)
			and heroX <= math.max(x, otherX)
			and heroY >= math.min(y, otherY)
			and heroY <= math.max(y, otherY)

		if hero:isAlive() and inside then
			table.insert(found, hero)
		end
	end

	if #found > 0 then
		self._selected = found
		self:_log()
	end
end

--- How many of the selected heroes have each priority. Those none have are left out.
---@param self Selection
---@return table<UnitPriority, integer>
function Selection:countPriorities()
	local counts = {}
	for _, hero in ipairs(self._selected) do
		if hero:isAlive() then
			local priority = hero:getPriority()
			counts[priority] = (counts[priority] or 0) + 1
		end
	end

	return counts
end

--- The priorities that at least one of the selected heroes can take
---@param self Selection
---@return table<UnitPriority, boolean>
function Selection:availablePriorities()
	local available = {}
	for _, hero in ipairs(self._selected) do
		for _, priority in ipairs({ "fight", "support", "objective" }) do
			available[priority] = available[priority] or (hero:isAlive() and hero:can(priority)) or nil
		end
	end

	return available
end

--- Takes heroes that are down out of the selection, moving it to another if that leaves none.
--- A selection the player cleared stays empty.
---@param self Selection
function Selection:dropDowned()
	local count = #self._selected

	for index = #self._selected, 1, -1 do
		if not self._selected[index]:isAlive() then
			table.remove(self._selected, index)
		end
	end

	if #self._selected == count or #self._selected > 0 then
		return
	end

	self:selectFirstStanding()
end

---@param self Selection
function Selection:selectFirstStanding()
	for _, hero in ipairs(self._heroes) do
		if hero:isAlive() then
			self._selected = { hero }
			self:_log()
			return
		end
	end
end

return Selection
