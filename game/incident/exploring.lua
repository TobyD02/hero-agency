local class = require("core.class")
local config = require("game.config.incident")

--- Where one unit is going to uncover more, and the way there
---@class Exploration
---@field goal Vec2? Nil when there was nowhere to go
---@field search boolean? Whether the goal is somewhere to look again, with nothing left to uncover
---@field canSearch boolean Whether there was anyone to search for
---@field route Vec2[] The tiles still to step through
---@field from Vec2 Where the unit has to be for this to hold
---@field revision integer What had been discovered when it was worked out

--- The explore action: walking to where something undiscovered is beside the floor. It goes only by
--- what has been discovered, so that no choice gives away what has not. Only the side whose
--- discoveries these are explores.
---
--- With nothing left to uncover and a villain still up, it searches: it walks to the floor out of
--- sight that was seen longest ago. It goes by that there is a villain left, never by where.
---@class Exploring : Action
---@field actsOnTheWay boolean
---@field _navigator Navigator
---@field _visibility Visibility
---@field _villains Unit[] All of them, asked only whether any is still up
---@field _plans table<Unit, Exploration>
local Exploring = class()

--- Makes a tile near where a friend is going worse than any that is not, however long ago it was seen
local TAKEN_COST = 1e12
--- Makes a tile seen longer ago better than any nearer one. More than a walk across any layout.
local AGE_COST = 1e5

--- On the way there is still room for what can be done in passing
Exploring.actsOnTheWay = true

---@param navigator Navigator
---@param visibility Visibility
---@param villains Unit[]
---@return Exploring
function Exploring.new(navigator, visibility, villains)
	local self = { _navigator = navigator, _visibility = visibility, _villains = villains, _plans = {} }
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

--- Where friends who are exploring or searching are going
---@param self Exploring
---@param unit Unit
---@param friends Unit[]
---@return Vec2[]
function Exploring:_takenBy(unit, friends)
	local taken = {}
	for _, friend in ipairs(friends) do
		local plan = self._plans[friend]
		if friend ~= unit and friend:isAlive() and friend:getDoing() == "explore" and plan and plan.goal then
			table.insert(taken, plan.goal)
		end
	end

	return taken
end

--- How much less worth going to a tile is for being near where friends are exploring
---@param self Exploring
---@param unit Unit
---@param friends Unit[]
---@return fun(x: number, y: number): number? extraFor Nil for a tile that uncovers nothing
function Exploring:_worth(unit, friends)
	local taken = self:_takenBy(unit, friends)

	return function(x, y)
		if not self._visibility:bordersUnknown(x, y) then
			return
		end

		local extra = 0
		for _, goal in ipairs(taken) do
			local goalX, goalY = goal:xy()
			local apart = math.sqrt((goalX - x) ^ 2 + (goalY - y) ^ 2)
			extra = extra + math.max(0, config.exploreSpacing - apart)
		end
		return extra
	end
end

--- Makes for the floor out of sight seen longest ago, the nearest of those, and away from where
--- friends are going if there is such a place
---@param self Exploring
---@param unit Unit
---@param friends Unit[]
---@return fun(x: number, y: number): number? extraFor Nil for a tile in sight
function Exploring:_staleness(unit, friends)
	local taken = self:_takenBy(unit, friends)

	return function(x, y)
		if self._visibility:isInSight(x, y) then
			return
		end

		local extra = self._visibility:getLastSeen(x, y) * AGE_COST
		for _, goal in ipairs(taken) do
			local goalX, goalY = goal:xy()
			if (goalX - x) ^ 2 + (goalY - y) ^ 2 < config.exploreSpacing ^ 2 then
				return extra + TAKEN_COST
			end
		end
		return extra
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
---@param friends Unit[]
---@param canSearch boolean
---@param last Exploration?
---@return Exploration
function Exploring:_plan(unit, friends, canSearch, last)
	local search, route, goal = false, nil, nil
	-- A place being searched is kept to until it is seen, whatever took the unit off the way there
	if canSearch and last and last.search and last.goal and not self._visibility:isInSight(last.goal:xy()) then
		search, goal = true, last.goal
		route = self._navigator:routeTo(unit, goal --[[@as Vec2]])
	end
	if not route then
		search = false
		route, goal = self._navigator:routeToNearest(unit, self:_worth(unit, friends))
		if not goal and canSearch then
			search = true
			route, goal = self._navigator:routeToNearest(unit, self:_staleness(unit, friends))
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
	if plan.from ~= unit:getNextTile() then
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

--- Where it is to go next. There is nowhere once nothing it can reach is left to uncover and there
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

	local plan = self._plans[unit]
	local canSearch = self:_canSearch(enemies)
	if not plan or not self:_holds(unit, plan, canSearch) then
		plan = self:_plan(unit, friends, canSearch, plan)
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
