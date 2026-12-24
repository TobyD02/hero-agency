local class = require("core.class")
local config = require("game.config.incident")

--- Keeps those who are exploring together: one leads, and the others stay within a few tiles of them
---@class ExploringParty
---@field _navigator Navigator
local ExploringParty = class()

---@param navigator Navigator
---@return ExploringParty
function ExploringParty.new(navigator)
	return setmetatable({ _navigator = navigator }, ExploringParty) --[[@as ExploringParty]]
end

---@param unit Unit
---@return RoleId
local function roleOf(unit)
	return unit:getAttributes():getCharacter().role
end

--- Whether someone goes about with the party: up, exploring by themselves and not under an order
---@param unit Unit
---@return boolean
local function isMember(unit)
	return unit:isAlive()
		and unit:isAuto()
		and unit:getInstructions():getCurrent() == nil
		and unit:getTactics():lists("explore")
end

--- Who leads: the first by role, and of those the first in the team, whatever they are doing now
---@param self ExploringParty
---@param friends Unit[] The whole team
---@return Unit?
function ExploringParty:getLeader(friends)
	local best, bestPlace = nil, math.huge
	for _, friend in ipairs(friends) do
		local place = config.exploreOrder[roleOf(friend)]
		if isMember(friend) and place < bestPlace then
			best, bestPlace = friend, place
		end
	end

	return best
end

--- The way for someone to close up with the leader
---@param self ExploringParty
---@param unit Unit
---@param leader Unit
---@return Vec2[]? route Empty if they are near enough, nil if there is no way there
function ExploringParty:routeTo(unit, leader)
	if self._navigator:walkingDistance(unit, leader, config.exploreBehind[roleOf(unit)]) then
		return {}
	end

	return self._navigator:routeTo(unit, leader:getNextTile())
end

--- Whether the leader should wait for someone who has fallen behind. One with no way to the leader
--- is not waited for.
---@param self ExploringParty
---@param leader Unit
---@param friends Unit[]
---@return boolean
function ExploringParty:isStrungOut(leader, friends)
	for _, friend in ipairs(friends) do
		if
			friend ~= leader
			and isMember(friend)
			and not self._navigator:walkingDistance(friend, leader, config.exploreWaitBeyond)
			and self._navigator:routeTo(friend, leader:getNextTile())
		then
			return true
		end
	end

	return false
end

return ExploringParty
