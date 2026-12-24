local class = require("core.class")
local ExploringParty = require("game.incident.exploring_party")
local Log = require("core.log")

--- The groups the player has split the heroes into: who is in which, and whom each is to be led by
---@class Groups
---@field _heroes Unit[] In the order of the squad
---@field _numbers table<Unit, integer>
---@field _chosen table<integer, Unit> The leader the player has chosen for each group with one
local Groups = class()

---@class Group
---@field number integer
---@field members Unit[] In the order of the squad, the downed included

--- Everyone starts in group 1
---@param heroes Unit[]
---@return Groups
function Groups.new(heroes)
	local numbers = {}
	for _, hero in ipairs(heroes) do
		numbers[hero] = 1
	end

	return setmetatable({ _heroes = heroes, _numbers = numbers, _chosen = {} }, Groups) --[[@as Groups]]
end

--- Puts each hero back as they were last left. Where two of a group were last its chosen leader, in
--- different squads, the first in this one is.
---@param self Groups
---@param members SquadMember[] The one each hero is playing, in the same order
function Groups:restore(members)
	for index, hero in ipairs(self._heroes) do
		local setup = members[index].profile.person.setup
		local number = setup and setup.group or 1
		self._numbers[hero] = number
		if setup and setup.leads then
			self._chosen[number] = self._chosen[number] or hero
		end
	end
end

--- Writes a hero's group, and whether they are its chosen leader, into how they are set up
---@param self Groups
---@param hero Unit
---@param setup UnitSetup
---@return UnitSetup setup The same one
function Groups:store(hero, setup)
	setup.group = self._numbers[hero]
	setup.leads = self._chosen[setup.group] == hero
	return setup
end

---@param self Groups
---@param unit Unit
---@return integer? number Nil for anyone but a hero
function Groups:numberOf(unit)
	return self._numbers[unit]
end

---@param self Groups
---@param number integer
---@return Unit[] members None if there is no such group
function Groups:membersIn(number)
	local members = {}
	for _, hero in ipairs(self._heroes) do
		if self._numbers[hero] == number then
			table.insert(members, hero)
		end
	end

	return members
end

--- Those in a unit's group, the unit included
---@param self Groups
---@param unit Unit
---@return Unit[] members None for anyone but a hero
function Groups:membersOf(unit)
	local number = self._numbers[unit]
	return number and self:membersIn(number) or {}
end

--- Every group, by number
---@param self Groups
---@return Group[]
function Groups:getAll()
	local groups, seen = {}, {}
	for _, hero in ipairs(self._heroes) do
		local number = self._numbers[hero]
		if not seen[number] then
			seen[number] = true
			table.insert(groups, { number = number, members = self:membersIn(number) })
		end
	end
	table.sort(groups, function(a, b)
		return a.number < b.number
	end)

	return groups
end

--- The lowest number no group has
---@param self Groups
---@return integer
function Groups:getFreeNumber()
	local number = 1
	while #self:membersIn(number) > 0 do
		number = number + 1
	end

	return number
end

--- Moves a hero to a group, which may be a new one. Being the chosen leader does not go with them.
---@param self Groups
---@param hero Unit
---@param number integer
function Groups:move(hero, number)
	local from = self._numbers[hero]
	if from == number then
		return
	end

	if self._chosen[from] == hero then
		self._chosen[from] = nil
	end
	self._numbers[hero] = number
	Log.debug("Moved to group", { hero = hero:getName(), group = number })
end

--- Makes a hero the chosen leader of their group, or if they are it already, goes back to choosing
--- by role
---@param self Groups
---@param hero Unit
function Groups:toggleLeader(hero)
	local number = self._numbers[hero]
	local chosen = self._chosen[number] ~= hero and hero or nil
	self._chosen[number] = chosen
	Log.debug("Leader chosen", { group = number, hero = chosen and chosen:getName() or "by role" })
end

--- Whom the player has chosen to lead a group, whether or not they can now
---@param self Groups
---@param number integer
---@return Unit?
function Groups:getChosen(number)
	return self._chosen[number]
end

--- Whether a unit is one for another to put first: in their group, or in a group with nobody left up.
--- Anyone but a hero is in no group, so villains are all one.
---@param self Groups
---@param unit Unit
---@param friend Unit
---@return boolean
function Groups:isOwnConcern(unit, friend)
	if self._numbers[unit] == self._numbers[friend] then
		return true
	end
	for _, other in ipairs(self:membersOf(friend)) do
		if other:isAlive() then
			return false
		end
	end

	return true
end

--- Who leads a group now: the chosen one if they can, or else by role
---@param self Groups
---@param number integer
---@return Unit? leader Nil if nobody in it is exploring by themselves
function Groups:getLeader(number)
	return ExploringParty.leaderAmong(self:membersIn(number), self._chosen[number])
end

return Groups
