local class = require("core.class")

--- Whom a unit goes after by itself: the enemy in sight who is the shortest walk away, with one
--- that has a taste for easy prey walking further for those who look it
---@class Targeting
---@field _navigator Navigator
---@field _quarry table<Unit, Unit> Whom each unit with a taste for prey is after
local Targeting = class()

---@param navigator Navigator
---@return Targeting
function Targeting.new(navigator)
	local self = { _navigator = navigator, _quarry = {} }
	return setmetatable(self, Targeting) --[[@as Targeting]]
end

--- How many tiles of extra walking an enemy is worth
---@param self Targeting
---@param unit Unit
---@param enemy Unit
---@return number
function Targeting:_appeal(unit, enemy)
	local prey = unit:getAttributes():getCharacter().prey
	if not prey then
		return 0
	end

	local appeal = prey.hurt * (1 - enemy:getHealth() / enemy:getMaxHealth())
		+ prey.exposed * (1 - enemy:getAvoidChance())
	local doing = enemy:getDoing()
	if doing == "heal" or doing == "revive" then
		appeal = appeal + prey.healer
	end
	-- Staying on one keeps it from turning back and forth between two much alike
	if self._quarry[unit] == enemy then
		appeal = appeal + prey.switch
	end

	return appeal
end

--- The most appealing enemy for the walk, of those given, if any is near enough
---@param self Targeting
---@param unit Unit
---@param enemies Unit[] Those it can see
---@return Unit?
function Targeting:choose(unit, enemies)
	local best, bestScore = nil, math.huge

	for _, enemy in ipairs(enemies) do
		if enemy:isAlive() then
			local appeal = self:_appeal(unit, enemy)
			-- No further than it will go, or than would still beat the best so far
			local limit = math.min(unit:getAttributes():getCharacter().seek, bestScore + appeal)
			local length = limit > 0 and self._navigator:walkingDistance(unit, enemy, limit)
			if length and length - appeal < bestScore then
				best, bestScore = enemy, length - appeal
			end
		end
	end

	if unit:getAttributes():getCharacter().prey then
		self._quarry[unit] = best
	end

	return best
end

return Targeting
