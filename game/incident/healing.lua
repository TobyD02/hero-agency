local class = require("core.class")
local config = require("game.config.incident")

--- What a unit set to heal does
---@class Healing
---@field _navigator Navigator
local Healing = class()

---@param navigator Navigator
---@return Healing
function Healing.new(navigator)
	return setmetatable({ _navigator = navigator }, Healing) --[[@as Healing]]
end

--- The most damaged friend within sight, itself included, or the nearest of those equally
--- damaged. The one already being seen to is kept unless another is much worse off.
---@param self Healing
---@param healer Unit
---@param friends Unit[]
---@return Unit?
function Healing:_choosePatient(healer, friends)
	local current = healer:getPatient()
	local best, bestMissing, bestLength = nil, 0, math.huge
	local currentMissing

	for _, friend in ipairs(friends) do
		local missing = friend:getMaxHealth() - friend:getHealth()

		if friend:isAlive() and missing > 0 then
			local length = self._navigator:walkingDistance(healer, friend, healer:getSight())

			if length then
				if friend == current then
					currentMissing = missing
				end
				if missing > bestMissing or (missing == bestMissing and length < bestLength) then
					best, bestMissing, bestLength = friend, missing, length
				end
			end
		end
	end

	if currentMissing and bestMissing - currentMissing < config.healerSwitchMargin then
		return current
	end

	return best
end

--- The nearest friend who is not healing, however far, for a healer with nobody to see to
---@param self Healing
---@param healer Unit
---@param friends Unit[]
---@return Unit?
function Healing:_nearestToFollow(healer, friends)
	local best, bestLength = nil, math.huge

	for _, friend in ipairs(friends) do
		if friend ~= healer and friend:isAlive() and friend:getAction() ~= "heal" then
			local length = self._navigator:walkingDistance(healer, friend, math.huge)
			if length and length < bestLength then
				best, bestLength = friend, length
			end
		end
	end

	return best
end

--- Heals the patient if next to them, or else goes to them. With no patient, stays near a friend.
---@param self Healing
---@param healer Unit
---@param friends Unit[]
---@param dt number
---@return CombatEvent? event Nil unless health was restored
function Healing:tend(healer, friends, dt)
	local patient = self:_choosePatient(healer, friends)
	healer:setPatient(patient)
	local target = patient or self:_nearestToFollow(healer, friends)

	-- A step under way is finished before anything else
	if not target or healer:getPath()[1] then
		return
	end

	if target ~= healer and not self._navigator:inReach(healer, target) then
		self._navigator:stepTowards(healer, target)
	elseif patient then
		local amount = patient:heal(healer:getHealRate() * dt)
		if amount > 0 then
			return { kind = "heal", by = healer, target = patient, ability = healer:getHealName(), amount = amount }
		end
	end
end

return Healing
