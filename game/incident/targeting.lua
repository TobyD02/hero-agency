local class = require("core.class")

--- Whom a unit goes after by itself: the enemy within sight who is the shortest walk away, with one
--- that has a taste for easy prey walking further for those who look it
---@class Targeting
---@field _navigator Navigator
---@field _visibility Visibility
---@field _quarry table<Unit, Unit> Whom each unit with a taste for prey is after
local Targeting = class()

---@param navigator Navigator
---@param visibility Visibility
---@return Targeting
function Targeting.new(navigator, visibility)
	local self = { _navigator = navigator, _visibility = visibility, _quarry = {} }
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

--- The most appealing enemy for the walk, if any is within sight and in a revealed room
---@param self Targeting
---@param unit Unit
---@param enemies Unit[]
---@return Unit?
function Targeting:choose(unit, enemies)
	local best, bestScore = nil, math.huge

	for _, enemy in ipairs(enemies) do
		if enemy:isAlive() and self._visibility:isRevealed(enemy:getPosition():xy()) then
			local appeal = self:_appeal(unit, enemy)
			-- No further than it can see, or than would still beat the best so far
			local limit = math.min(unit:getAttributes():getCharacter().sight, bestScore + appeal)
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
