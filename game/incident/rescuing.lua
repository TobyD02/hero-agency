local class = require("core.class")

--- How units save civilians, whether ordered to or because it is their priority
---@class Rescuing
---@field _civilians Civilian[]
---@field _navigator Navigator
---@field _visibility Visibility
local Rescuing = class()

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

--- The civilian a unit is to save: the one it has, or with the objective as its priority the
--- nearest it can
---@param self Rescuing
---@param unit Unit
---@return Civilian?
function Rescuing:choose(unit)
	local civilian = unit:getRescue()
	if unit:getPriority() ~= "objective" then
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
---@param dt number
---@return Unit? blocker An enemy that is in the only way there
function Rescuing:save(hero, civilian, dt)
	-- A step under way is finished before anything else
	if hero:getPath()[1] then
		return
	end

	if self._navigator:inReach(hero, civilian) then
		civilian:save(hero, dt)
	else
		return self._navigator:stepTowards(hero, civilian)
	end
end

return Rescuing
