local class = require("core.class")
local config = require("game.config.incident")

--- Keeps those of each group who are exploring together: one leads, and the others stay within reach
--- of them
---@class ExploringParty
---@field _navigator Navigator
---@field _groups Groups
local ExploringParty = class()

---@param navigator Navigator
---@param groups Groups
---@return ExploringParty
function ExploringParty.new(navigator, groups)
	return setmetatable({ _navigator = navigator, _groups = groups }, ExploringParty) --[[@as ExploringParty]]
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

--- Who of some leads: the chosen one, or else the first by role, and of those the first in the team,
--- whatever they are doing now. Only one who goes about with the party can.
---@param friends Unit[]
---@param chosen Unit? Whom the player has chosen, if anyone
---@return Unit?
function ExploringParty.leaderAmong(friends, chosen)
	local best, bestPlace = nil, math.huge
	for _, friend in ipairs(friends) do
		if isMember(friend) then
			local place = friend == chosen and 0 or config.exploreOrder[roleOf(friend)]
			if place < bestPlace then
				best, bestPlace = friend, place
			end
		end
	end

	return best
end

--- Who leads a hero's group
---@param self ExploringParty
---@param unit Unit
---@return Unit?
function ExploringParty:getLeader(unit)
	return self._groups:getLeader(self._groups:numberOf(unit) --[[@as integer]])
end

--- Who leads each of the other groups
---@param self ExploringParty
---@param unit Unit
---@return Unit[]
function ExploringParty:getOtherLeaders(unit)
	local own, leaders = self._groups:numberOf(unit), {}
	for _, group in ipairs(self._groups:getAll()) do
		if group.number ~= own then
			table.insert(leaders, self._groups:getLeader(group.number))
		end
	end

	return leaders
end

--- How near to a leader someone keeps while they go their own way
---@param unit Unit
---@return number tiles
local function reachOf(unit)
	return config.exploreReach[roleOf(unit)]
end

--- Whether someone is near enough to the leader to go their own way
---@param self ExploringParty
---@param unit Unit
---@param leader Unit
---@param closing boolean Whether they are on the way back, which they carry on with until well in reach
---@return boolean
function ExploringParty:isInReach(unit, leader, closing)
	local limit = closing and config.exploreCloseTo or reachOf(unit)
	return self._navigator:walkingDistance(unit, leader, limit) ~= nil
end

--- Whether a place is in reach of the leader, in a straight line
---@param self ExploringParty
---@param unit Unit
---@param leader Unit
---@param x number
---@param y number
---@return boolean
function ExploringParty:isPlaceInReach(unit, leader, x, y)
	local leaderX, leaderY = leader:getNextTile():xy()
	return (leaderX - x) ^ 2 + (leaderY - y) ^ 2 <= reachOf(unit) ^ 2
end

--- How much a place is worth avoiding for being near where others are
---@param x number
---@param y number
---@param taken Vec2[]
---@return number
local function crowding(x, y, taken)
	local total = 0
	for _, place in ipairs(taken) do
		local placeX, placeY = place:xy()
		local apart = math.sqrt((placeX - x) ^ 2 + (placeY - y) ^ 2)
		total = total + math.max(0, config.exploreSpacing - apart)
	end

	return total
end

--- Makes places near where others are count as more walking
---@param extraFor fun(x: number, y: number): number? As for Navigator:routeToNearest
---@param taken Vec2[] Where the others are, or are going
---@return fun(x: number, y: number): number?
function ExploringParty.spread(extraFor, taken)
	return function(x, y)
		local extra = extraFor(x, y)
		return extra and extra + crowding(x, y, taken)
	end
end

--- The way to the best place in reach of the leader, never leaving it
---@param self ExploringParty
---@param unit Unit
---@param leader Unit
---@param taken Vec2[] Where the others are, or are going
---@param extraFor fun(x: number, y: number): number? As for Navigator:routeToNearest
---@return Vec2[]? route
---@return Vec2? goal
function ExploringParty:routeWithin(unit, leader, taken, extraFor)
	return self._navigator:routeToNearest(unit, ExploringParty.spread(extraFor, taken), function(x, y)
		return self:isPlaceInReach(unit, leader, x, y)
	end)
end

--- The way back to the leader, to be followed until in reach. It goes to where they stand, as what is
--- near in a straight line may be behind a wall.
---@param self ExploringParty
---@param unit Unit
---@param leader Unit
---@return Vec2[]? route Nil if there is no way there
function ExploringParty:routeBack(unit, leader)
	return self._navigator:routeTo(unit, leader:getNextTile())
end

--- Whether the leader should wait for someone who has fallen behind. One with no way to the leader
--- is not waited for.
---@param self ExploringParty
---@param leader Unit
---@param friends Unit[]
---@return boolean
function ExploringParty:isStrungOut(leader, friends)
	local room = config.exploreWaitBeyond + #friends * config.exploreQueueRoom
	for _, friend in ipairs(friends) do
		-- One in reach stays where they are, so a leader who waited for them would wait for good
		local furthest = math.max(room, reachOf(friend) + 1)
		if
			friend ~= leader
			and isMember(friend)
			and not self._navigator:walkingDistance(friend, leader, furthest)
			and self._navigator:routeTo(friend, leader:getNextTile())
		then
			return true
		end
	end

	return false
end

return ExploringParty
