local class = require("core.class")

--- What the units who patrol a room together remember of it. They go about it a leg at a time, each
--- to a tile near the same spot, and none sets off again until all have finished.
---@class PatrolTeam
---@field _home integer The room they patrol
---@field _members Unit[]
---@field _post Vec2? Where they always go back to, in place of moving about the room
---@field _spot Vec2? Where this leg is to
---@field _tiles table<Unit, Vec2> Where each is still walking to
---@field _rests table<Unit, number> Seconds before each sets off
local PatrolTeam = class()

---@param home integer
---@param members Unit[]
---@param post Vec2?
---@return PatrolTeam
function PatrolTeam.new(home, members, post)
	local self = { _home = home, _members = members, _post = post, _tiles = {}, _rests = {} }
	return setmetatable(self, PatrolTeam) --[[@as PatrolTeam]]
end

---@param self PatrolTeam
---@return integer
function PatrolTeam:getHome()
	return self._home
end

---@param self PatrolTeam
---@return Vec2?
function PatrolTeam:getPost()
	return self._post
end

--- Those still up
---@param self PatrolTeam
---@return Unit[]
function PatrolTeam:getStanding()
	local standing = {}
	for _, member in ipairs(self._members) do
		if member:isAlive() then
			table.insert(standing, member)
		end
	end

	return standing
end

--- Sends each of those standing to a tile, after a rest
---@param self PatrolTeam
---@param spot Vec2 The middle of where they are going
---@param tiles Vec2[] One for each of getStanding, in its order
---@param rest number Seconds
function PatrolTeam:setLeg(spot, tiles, rest)
	self._spot, self._tiles, self._rests = spot, {}, {}
	for index, member in ipairs(self:getStanding()) do
		self._tiles[member] = tiles[index]
		self._rests[member] = rest
	end
end

---@param self PatrolTeam
---@param unit Unit
---@return Vec2? tile Nil once it has finished the leg
function PatrolTeam:getTile(unit)
	return self._tiles[unit]
end

--- Ends a unit's part in the leg, whether it got there or is shut out
---@param self PatrolTeam
---@param unit Unit
function PatrolTeam:finish(unit)
	self._tiles[unit] = nil
end

--- Sends a unit after the others without resting first
---@param self PatrolTeam
---@param unit Unit
function PatrolTeam:hurry(unit)
	self._tiles[unit] = self._tiles[unit] or self._spot
	self._rests[unit] = 0
end

--- Whether everyone still up has finished the leg
---@param self PatrolTeam
---@return boolean
function PatrolTeam:isLegOver()
	for _, member in ipairs(self:getStanding()) do
		if self._tiles[member] then
			return false
		end
	end

	return true
end

--- Lets time pass for a unit that is resting
---@param self PatrolTeam
---@param unit Unit
---@param dt number
---@return boolean resting Whether it was still resting
function PatrolTeam:waitOut(unit, dt)
	local rest = self._rests[unit]
	if not rest or rest <= 0 then
		return false
	end

	self._rests[unit] = rest - dt
	return true
end

return PatrolTeam
