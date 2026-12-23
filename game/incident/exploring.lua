local class = require("core.class")
local config = require("game.config.incident")

--- Where one unit is going to uncover more, and the way there
---@class Exploration
---@field goal Vec2? Nil when there was nowhere to go
---@field route Vec2[] The tiles still to step through
---@field from Vec2 Where the unit has to be for this to hold
---@field revision integer What had been discovered when it was worked out

--- The explore action: walking to where something undiscovered is beside the floor. It goes only by
--- what has been discovered, so that no choice gives away what has not. Only the side whose
--- discoveries these are explores.
---@class Exploring : Action
---@field actsOnTheWay boolean
---@field _navigator Navigator
---@field _visibility Visibility
---@field _plans table<Unit, Exploration>
local Exploring = class()

--- On the way there is still room for what can be done in passing
Exploring.actsOnTheWay = true

---@param navigator Navigator
---@param visibility Visibility
---@return Exploring
function Exploring.new(navigator, visibility)
	local self = { _navigator = navigator, _visibility = visibility, _plans = {} }
	return setmetatable(self, Exploring) --[[@as Exploring]]
end

--- How much less worth going to a tile is for being near where friends are exploring
---@param self Exploring
---@param unit Unit
---@param friends Unit[]
---@return fun(x: number, y: number): number? extraFor Nil for a tile that uncovers nothing
function Exploring:_worth(unit, friends)
	local taken = {}
	for _, friend in ipairs(friends) do
		local plan = self._plans[friend]
		if friend ~= unit and friend:isAlive() and friend:getDoing() == "explore" and plan and plan.goal then
			table.insert(taken, plan.goal)
		end
	end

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

--- Whether what was worked out before still holds. A place is kept to for as long as it has something
--- to uncover, which keeps a unit from turning back and forth between two much alike.
---@param self Exploring
---@param unit Unit
---@param plan Exploration
---@return boolean
function Exploring:_holds(unit, plan)
	if plan.from ~= unit:getNextTile() then
		return false
	end
	if not plan.goal then
		return plan.revision == self._visibility:getRevision()
	end

	return self._visibility:bordersUnknown(plan.goal:xy())
end

---@param enemies Unit[] Those in sight, down ones included
---@return boolean
local function hasStanding(enemies)
	for _, enemy in ipairs(enemies) do
		if enemy:isAlive() then
			return true
		end
	end

	return false
end

--- Where it is to go next. There is nowhere once nothing it can reach is left to uncover, and one
--- leaving enemies alone does not go on with one in sight.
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
	if not plan or not self:_holds(unit, plan) then
		local route, goal = self._navigator:routeToNearest(unit, self:_worth(unit, friends))
		plan = { goal = goal, route = route or {}, from = unit:getNextTile(), revision = self._visibility:getRevision() }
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
