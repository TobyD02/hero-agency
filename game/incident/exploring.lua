local class = require("core.class")
local ExploringParty = require("game.incident.exploring_party")

--- Where one unit is going to uncover more, and the way there
---@class Exploration
---@field goal Vec2? Nil when there was nowhere to go
---@field search boolean? Whether the goal is somewhere to look again, with nothing left to uncover
---@field canSearch boolean Whether there was anyone to search for
---@field route Vec2[] The tiles still to step through
---@field from Vec2 Where the unit has to be for this to hold
---@field revision integer What had been discovered when it was worked out
---@field leader Unit? Whom it is going after, if it is not finding its own way

--- The explore action: walking to where something undiscovered is beside the floor. It goes only by
--- what has been discovered, so that no choice gives away what has not. Only the side whose
--- discoveries these are explores.
---
--- With nothing left to uncover and a villain still up, it searches: it walks to the floor out of
--- sight that was seen longest ago. It goes by that there is a villain left, never by where.
---
--- Those exploring stay together: only whoever leads finds the way, and the others go after them.
---@class Exploring : Action
---@field actsOnTheWay boolean
---@field _navigator Navigator
---@field _visibility Visibility
---@field _villains Unit[] All of them, asked only whether any is still up
---@field _plans table<Unit, Exploration>
---@field _party ExploringParty
local Exploring = class()

--- Makes a tile seen longer ago better than any nearer one. More than a walk across any layout.
local AGE_COST = 1e5

--- On the way there is still room for what can be done in passing
Exploring.actsOnTheWay = true

---@param navigator Navigator
---@param visibility Visibility
---@param villains Unit[]
---@return Exploring
function Exploring.new(navigator, visibility, villains)
	local self = {
		_navigator = navigator,
		_visibility = visibility,
		_villains = villains,
		_plans = {},
		_party = ExploringParty.new(navigator),
	}
	return setmetatable(self, Exploring) --[[@as Exploring]]
end

---@param enemies Unit[] Down ones included
---@return boolean
local function hasStanding(enemies)
	for _, enemy in ipairs(enemies) do
		if enemy:isAlive() then
			return true
		end
	end

	return false
end

--- Picks floor beside something undiscovered, however far
---@param self Exploring
---@return fun(x: number, y: number): number? extraFor Nil for a tile that uncovers nothing
function Exploring:_worth()
	return function(x, y)
		return self._visibility:bordersUnknown(x, y) and 0 or nil
	end
end

--- Makes for the floor out of sight seen longest ago, the nearest of those
---@param self Exploring
---@return fun(x: number, y: number): number? extraFor Nil for a tile in sight
function Exploring:_staleness()
	return function(x, y)
		if not self._visibility:isInSight(x, y) then
			return self._visibility:getLastSeen(x, y) * AGE_COST
		end
	end
end

---@param self Exploring
---@param enemies Unit[] Those in sight, down ones included
---@return boolean
function Exploring:_canSearch(enemies)
	return hasStanding(self._villains) and not hasStanding(enemies)
end

--- A new plan: somewhere to uncover more, or failing that somewhere to search
---@param self Exploring
---@param unit Unit
---@param canSearch boolean
---@param last Exploration?
---@return Exploration
function Exploring:_plan(unit, canSearch, last)
	local search, route, goal = false, nil, nil
	-- A place being searched is kept to until it is seen, whatever took the unit off the way there
	if canSearch and last and last.search and last.goal and not self._visibility:isInSight(last.goal:xy()) then
		search, goal = true, last.goal
		route = self._navigator:routeTo(unit, goal --[[@as Vec2]])
	end
	if not route then
		search = false
		route, goal = self._navigator:routeToNearest(unit, self:_worth())
		if not goal and canSearch then
			search = true
			route, goal = self._navigator:routeToNearest(unit, self:_staleness())
		end
	end

	return {
		goal = goal,
		search = search,
		canSearch = canSearch,
		route = route or {},
		from = unit:getNextTile(),
		revision = self._visibility:getRevision(),
	}
end

--- Whether what was worked out before still holds. A place is kept to for as long as it has something
--- to uncover, which keeps a unit from turning back and forth between two much alike.
---@param self Exploring
---@param unit Unit
---@param plan Exploration
---@param canSearch boolean
---@return boolean
function Exploring:_holds(unit, plan, canSearch)
	if plan.leader or plan.from ~= unit:getNextTile() then
		return false
	end
	if not plan.goal then
		return plan.revision == self._visibility:getRevision() and plan.canSearch == canSearch
	end
	if plan.search then
		return canSearch and not self._visibility:isInSight(plan.goal:xy())
	end

	return self._visibility:bordersUnknown(plan.goal:xy())
end

--- Staying near the leader, a step at a time as they move
---@param self Exploring
---@param unit Unit
---@param leader Unit
---@return Exploration? plan With no goal if it is near enough. Nil if there is no way to them.
function Exploring:_follow(unit, leader)
	local plan = self._plans[unit]
	if plan and plan.leader == leader and unit:getPath()[1] then
		return plan
	end

	local route = self._party:routeTo(unit, leader)
	if not route then
		return
	end

	plan = {
		goal = route[1] and leader:getNextTile(),
		canSearch = false,
		route = route,
		from = unit:getNextTile(),
		revision = self._visibility:getRevision(),
		leader = leader,
	}
	self._plans[unit] = plan
	return plan
end

--- Where it is to go next: after whoever leads, or for the leader somewhere new. There is nowhere once nothing it can reach is left to uncover and there
--- is nobody to search for, and one leaving enemies alone does not go on with one in sight.
---@param self Exploring
---@param unit Unit
---@param friends Unit[]
---@param enemies Unit[]
---@param inPassing boolean? Exploring takes walking, so there is nothing to do in passing
---@return Exploration?
function Exploring:choose(unit, friends, enemies, inPassing)
	if inPassing or not self._visibility:isMember(unit) then
		return
	end
	if unit:getTactics():isHoldingBack() and hasStanding(enemies) then
		return
	end

	local leader = self._party:getLeader(friends)
	if leader and leader ~= unit then
		local following = self:_follow(unit, leader)
		if following then
			-- Near enough, it is still with the party while that explores, but free to fight
			local waits = leader:getDoing() == "explore" and not hasStanding(enemies)
			return (following.goal or waits) and following or nil
		end
	elseif leader and not unit:getPath()[1] and self._party:isStrungOut(unit, friends) then
		return
	end

	local plan = self._plans[unit]
	local canSearch = self:_canSearch(enemies)
	if not plan or not self:_holds(unit, plan, canSearch) then
		plan = self:_plan(unit, canSearch, plan)
		self._plans[unit] = plan
	end

	if plan.goal then
		return plan
	end
end

--- Walks on
---@param self Exploring
---@param unit Unit
---@param plan Exploration
---@return CombatEvent? event Never one
---@return Unit? blocker An enemy that is in the way
function Exploring:perform(unit, plan)
	-- A step under way is finished before anything else
	if unit:getPath()[1] then
		return
	end

	local stop, rest, blocker = self._navigator:followRoute(unit, plan.route)
	if stop then
		plan.from, plan.route = stop, rest --[[@as Vec2[] ]]
	end

	return nil, blocker
end

return Exploring
