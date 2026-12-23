local class = require("core.class")
local Vec2 = require("core.math.vec2")

--- What one team sees between them of their enemies, and where they last saw each. What one of them
--- sees, all of them know, and no other team does.
---@class Sightings
---@field _visibility Visibility What the team sees
---@field _members Unit[]
---@field _enemies Unit[]
---@field _noticing Noticing Decides which of those in line of sight are made out
---@field _lastSeen table<Unit, Vec2> The tile each enemy was last seen on, until forgotten
local Sightings = class()

---@param visibility Visibility Of the same members
---@param members Unit[]
---@param enemies Unit[]
---@param noticing Noticing Of the same visibility and members
---@return Sightings
function Sightings.new(visibility, members, enemies, noticing)
	local self = setmetatable({
		_visibility = visibility,
		_members = members,
		_enemies = enemies,
		_noticing = noticing,
		_lastSeen = {},
	}, Sightings)
	self:update(0)
	return self --[[@as Sightings]]
end

---@param self Sightings
---@return Unit[]
function Sightings:getMembers()
	return self._members
end

---@param self Sightings
---@param enemy Unit
---@return boolean
function Sightings:sees(enemy)
	return self._visibility:sees(enemy)
end

--- The enemies the team sees now, down ones included
---@param self Sightings
---@return Unit[]
function Sightings:getSeen()
	local seen = {}
	for _, enemy in ipairs(self._enemies) do
		if self:sees(enemy) then
			table.insert(seen, enemy)
		end
	end

	return seen
end

--- Has a unit noticed, if it is an enemy in line of sight, for having done something to draw the eye
---@param self Sightings
---@param unit Unit
---@return boolean found Whether this gave away one who was hidden
function Sightings:giveAway(unit)
	for _, enemy in ipairs(self._enemies) do
		if enemy == unit then
			return self._noticing:giveAway(unit)
		end
	end

	return false
end

--- Looks again, noting where each enemy in sight is and forgetting any who are down
---@param self Sightings
---@param dt number
---@return Unit[] found Those sneaking who have just been given away
function Sightings:update(dt)
	self._visibility:update()
	local found = self._noticing:update(dt, self._enemies)

	for _, enemy in ipairs(self._enemies) do
		if not enemy:isAlive() then
			self._lastSeen[enemy] = nil
		elseif self:sees(enemy) then
			local x, y = enemy:getPosition():xy()
			local tile = Vec2.new(math.floor(x + 0.5), math.floor(y + 0.5))
			if tile ~= self._lastSeen[enemy] then
				self._lastSeen[enemy] = tile
			end
		end
	end

	return found
end

--- Where an enemy who is still up was last seen, unless that has been forgotten
---@param self Sightings
---@param enemy Unit
---@return Vec2?
function Sightings:lastSeen(enemy)
	return enemy:isAlive() and self._lastSeen[enemy] or nil
end

---@param self Sightings
---@param enemy Unit
function Sightings:forget(enemy)
	self._lastSeen[enemy] = nil
end

return Sightings
