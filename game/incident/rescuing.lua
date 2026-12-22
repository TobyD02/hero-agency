local class = require("core.class")

--- The save action, taken because a unit was ordered to or because its list has it
---@class Rescuing : Action
---@field actsOnTheWay boolean
---@field _civilians Civilian[]
---@field _navigator Navigator
---@field _visibility Visibility
local Rescuing = class()

--- On the way to a civilian there is still room for what can be done in passing
Rescuing.actsOnTheWay = true

---@param civilians Civilian[]
---@param navigator Navigator
---@param visibility Visibility
---@return Rescuing
function Rescuing.new(civilians, navigator, visibility)
	local self = { _civilians = civilians, _navigator = navigator, _visibility = visibility }
	return setmetatable(self, Rescuing) --[[@as Rescuing]]
end

--- The civilian with the shortest walk, of those still waiting in a revealed room whom nobody else
--- is saving
---@param self Rescuing
---@param hero Unit
---@return Civilian?
function Rescuing:_nearest(hero)
	local best, bestLength = nil, math.huge

	for _, civilian in ipairs(self._civilians) do
		local open = not civilian:isSaved()
			and not civilian:isBeingSavedByOther(hero)
			and self._visibility:isRevealed(civilian:getPosition():xy())
		local length = open and self._navigator:walkingDistance(hero, civilian, bestLength)
		if length then
			best, bestLength = civilian, length
		end
	end

	return best
end

--- The civilian a unit is to save: the one it has, or if saving is in its list the nearest it can
---@param self Rescuing
---@param unit Unit
---@param _friends Unit[]
---@param _enemies Unit[]
---@param inPassing boolean? Saving takes standing still, so there is never anyone to save in passing
---@return Civilian?
function Rescuing:choose(unit, _friends, _enemies, inPassing)
	if inPassing then
		return
	end

	local civilian = unit:getRescue()
	if not unit:getTactics():lists("save") then
		return civilian
	end

	if not civilian or civilian:isBeingSavedByOther(unit) then
		civilian = self:_nearest(unit)
		unit:setRescue(civilian)
	end

	return civilian
end

--- Goes to the civilian, then saves them
---@param self Rescuing
---@param hero Unit
---@param civilian Civilian
---@param _friends Unit[]
---@param _enemies Unit[]
---@param dt number
---@return CombatEvent? event Never one
---@return Unit? blocker An enemy that is in the only way there
function Rescuing:perform(hero, civilian, _friends, _enemies, dt)
	-- A step under way is finished before anything else
	if hero:getPath()[1] then
		return
	end

	if self._navigator:inReach(hero, civilian) then
		civilian:save(hero, dt)
	else
		return nil, self._navigator:stepTowards(hero, civilian)
	end
end

return Rescuing
