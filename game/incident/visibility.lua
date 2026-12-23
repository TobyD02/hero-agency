local class = require("core.class")

--- What a team can see between them, and what they have discovered. It is worked out again only as
--- one of them changes tile or goes down.
---@class Visibility
---@field _layout Layout
---@field _vision Vision
---@field _members Unit[]
---@field _isMember table<Unit, boolean>
---@field _inSight table<integer, boolean> Tiles seen now, by index, walls beside seen floor included
---@field _discovered table<integer, boolean> Those that have ever been
---@field _lastSeen table<integer, integer> The revision each floor tile was last in sight at
---@field _from integer[] The tiles it was last worked out from, by index
---@field _revision integer Goes up each time it is worked out again
---@field _hidden table<Unit, boolean> Enemies sneaking unnoticed, whom the team cannot make out
local Visibility = class()

--- To the tiles that share a side with one, which are always seen from it
local BESIDE = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }

---@param layout Layout
---@param vision Vision
---@param members Unit[]
---@return Visibility
function Visibility.new(layout, vision, members)
	local isMember = {}
	for _, member in ipairs(members) do
		isMember[member] = true
	end

	local self = setmetatable({
		_layout = layout,
		_vision = vision,
		_members = members,
		_isMember = isMember,
		_inSight = {},
		_discovered = {},
		_lastSeen = {},
		_from = {},
		_revision = 0,
		_hidden = {},
	}, Visibility)
	self:update()
	return self --[[@as Visibility]]
end

--- The tile someone is on
---@param who Unit|Civilian
---@return integer x
---@return integer y
local function tileOf(who)
	local x, y = who:getPosition():xy()
	return math.floor(x + 0.5), math.floor(y + 0.5)
end

--- Marks a floor tile and the walls around it
---@param self Visibility
---@param marks table<integer, boolean>
---@param index integer
function Visibility:_mark(marks, index)
	local x, y = self._vision:tileAt(index)
	marks[index] = true

	for otherY = y - 1, y + 1 do
		for otherX = x - 1, x + 1 do
			if not self._layout:isWalkable(otherX, otherY) and not self._layout:isOutside(otherX, otherY) then
				marks[self._vision:indexOf(otherX, otherY)] = true
			end
		end
	end
end

--- Whether anyone is on another tile than last time, or is no longer up, noting where all now are
---@param self Visibility
---@return boolean
function Visibility:_hasMoved()
	local moved, count = false, 0
	for _, member in ipairs(self._members) do
		if member:isAlive() then
			count = count + 1
			local index = self._vision:indexOf(tileOf(member))
			moved = moved or self._from[count] ~= index
			self._from[count] = index
		end
	end
	for index = #self._from, count + 1, -1 do
		self._from[index], moved = nil, true
	end

	return moved
end

--- Looks again, if anyone has moved to another tile since the last time
---@param self Visibility
function Visibility:update()
	if not self:_hasMoved() then
		return
	end
	self._inSight = {}
	self._revision = self._revision + 1

	for _, from in ipairs(self._from) do
		local view = self._vision:from(self._vision:tileAt(from))
		for _, index in ipairs(view.seen) do
			self:_mark(self._inSight, index)
			self:_mark(self._discovered, index)
			self._lastSeen[index] = self._revision
		end
		-- So that there is always a way, over discovered floor, to any that has been seen
		for _, index in ipairs(view.passed) do
			self:_mark(self._discovered, index)
		end
	end
end

---@param self Visibility
---@param marks table<integer, boolean>
---@param x number Whole, as is y
---@param y number
---@return boolean
function Visibility:_has(marks, x, y)
	return not self._layout:isOutside(x, y) and marks[self._vision:indexOf(x, y)] == true
end

--- Whether a tile is seen now
---@param self Visibility
---@param x number Whole, as is y
---@param y number
---@return boolean
function Visibility:isInSight(x, y)
	return self:_has(self._inSight, x, y)
end

--- Whether a tile has ever been seen
---@param self Visibility
---@param x number Whole, as is y
---@param y number
---@return boolean
function Visibility:isDiscovered(x, y)
	return self:_has(self._discovered, x, y)
end

--- How long ago a floor tile was last in sight: the lower, the longer ago. It counts in revisions.
---@param self Visibility
---@param x number Whole, as is y
---@param y number
---@return integer revision 0 if it never has been
function Visibility:getLastSeen(x, y)
	return not self._layout:isOutside(x, y) and self._lastSeen[self._vision:indexOf(x, y)] or 0
end

--- Whether there is anything undiscovered right beside a tile, so that standing on it would uncover
--- it. Every wall beside discovered floor is discovered, so this tells nothing that is not shown.
---@param self Visibility
---@param x number Whole, as is y, of a discovered floor tile
---@param y number
---@return boolean
function Visibility:bordersUnknown(x, y)
	for _, step in ipairs(BESIDE) do
		local otherX, otherY = x + step[1], y + step[2]
		if not self._layout:isOutside(otherX, otherY) and not self:isDiscovered(otherX, otherY) then
			return true
		end
	end

	return false
end

--- Changes whenever what is seen or discovered may have
---@param self Visibility
---@return integer
function Visibility:getRevision()
	return self._revision
end

---@param self Visibility
---@param unit Unit
---@return boolean
function Visibility:isMember(unit)
	return self._isMember[unit] == true
end

--- Sets whether an enemy is one the team cannot make out, though in its line of sight
---@param self Visibility
---@param unit Unit
---@param hidden boolean
function Visibility:setHidden(unit, hidden)
	self._hidden[unit] = hidden or nil
end

--- Whether the team sees someone now
---@param self Visibility
---@param who Unit|Civilian
---@return boolean
function Visibility:sees(who)
	return not self._hidden[who] and self:isInSight(tileOf(who))
end

--- Whether someone has been found who does not move, as civilians don't
---@param self Visibility
---@param who Civilian
---@return boolean
function Visibility:hasFound(who)
	return self:isDiscovered(tileOf(who))
end

--- Whether the team know where a unit is: it is one of them, or one of them sees it
---@param self Visibility
---@param unit Unit
---@return boolean
function Visibility:isShown(unit)
	return self._isMember[unit] or self:sees(unit)
end

--- Whether a unit may plan a way over a tile: the team only over what they have discovered
---@param self Visibility
---@param unit Unit
---@param x number Whole, as is y
---@param y number
---@return boolean
function Visibility:knows(unit, x, y)
	return not self._isMember[unit] or self:isDiscovered(x, y)
end

return Visibility
