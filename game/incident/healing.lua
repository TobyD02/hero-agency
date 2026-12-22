local class = require("core.class")
local config = require("game.config.incident")

--- What a unit whose priority is support does
---@class Healing
---@field _navigator Navigator
local Healing = class()

--- A downed friend counts as this many times their health missing, so they come before the damaged
local DOWNED_WEIGHT = 2

---@param navigator Navigator
---@return Healing
function Healing.new(navigator)
	return setmetatable({ _navigator = navigator }, Healing) --[[@as Healing]]
end

--- How badly a friend needs this healer: 0 if there is nothing to be done for them
---@param healer Unit
---@param friend Unit
---@return number
local function needOf(healer, friend)
	-- What it could keep up for a second
	local ability = healer:getEnergy():getUsable("support", 1)
	if not friend:isAlive() then
		return friend:getMaxHealth() * DOWNED_WEIGHT
	elseif ability and ability.strength > 0 then
		return friend:getMaxHealth() - friend:getHealth()
	end

	return 0
end

--- Whether the friend can be treated from where the healer is
---@param self Healing
---@param healer Unit
---@param friend Unit
---@return boolean
function Healing:_canTreat(healer, friend)
	return friend == healer or self._navigator:inReach(healer, friend)
end

--- The friend within sight who is down or else most damaged, itself included, or the nearest of
--- those equally so. The one already being seen to is kept unless another is much worse off.
---@param self Healing
---@param healer Unit
---@param friends Unit[]
---@param inReachOnly boolean? Only those it can treat from where it is
---@return Unit?
function Healing:_choosePatient(healer, friends, inReachOnly)
	local current = healer:getPatient()
	local best, bestNeed, bestLength = nil, 0, math.huge
	local currentNeed

	for _, friend in ipairs(friends) do
		local need = needOf(healer, friend)

		if need > 0 and (not inReachOnly or self:_canTreat(healer, friend)) then
			local length = self._navigator:walkingDistance(healer, friend, healer:getSight())

			if length then
				if friend == current then
					currentNeed = need
				end
				if need > bestNeed or (need == bestNeed and length < bestLength) then
					best, bestNeed, bestLength = friend, need, length
				end
			end
		end
	end

	if currentNeed and bestNeed - currentNeed < config.healerSwitchMargin then
		return current
	end

	return best
end

--- The nearest friend who is not supporting, however far, for a healer with nobody to see to
---@param self Healing
---@param healer Unit
---@param friends Unit[]
---@return Unit?
function Healing:_nearestToFollow(healer, friends)
	local best, bestLength = nil, math.huge

	for _, friend in ipairs(friends) do
		if friend ~= healer and friend:isAlive() and friend:getPriority() ~= "support" then
			local length = self._navigator:walkingDistance(healer, friend, math.huge)
			if length and length < bestLength then
				best, bestLength = friend, length
			end
		end
	end

	return best
end

--- Gets a downed patient up, or restores a damaged one's health
---@param healer Unit
---@param patient Unit
---@param dt number
---@return CombatEvent? event Nil unless something came of it
local function treat(healer, patient, dt)
	-- Too little to pay for it means waiting until there is enough
	local ability = healer:getEnergy():getUsable("support", dt)
	if not ability then
		return
	end
	local damaged = patient:getHealth() < patient:getMaxHealth() and ability.strength > 0
	if patient:isAlive() and not damaged then
		return
	end
	healer:getEnergy():pay(ability, dt)

	local kind, amount = "heal", 0
	if not patient:isAlive() then
		if patient:tendDowned(dt) then
			kind, amount = "revive", patient:getHealth()
		end
	else
		amount = patient:heal(ability.strength * dt)
	end

	if amount > 0 then
		return { kind = kind, by = healer, target = patient, ability = ability.name, amount = amount }
	end
end

--- Treats whoever needs it most of those next to the healer, itself included, without moving it
---@param self Healing
---@param healer Unit
---@param friends Unit[]
---@param dt number
---@return CombatEvent? event Nil unless a friend was healed or got up
function Healing:tendInReach(healer, friends, dt)
	local patient = self:_choosePatient(healer, friends, true)
	healer:setPatient(patient)
	if patient then
		return treat(healer, patient, dt)
	end
end

--- Treats the patient if next to them, or else goes to them. With no patient, stays near a friend.
---@param self Healing
---@param healer Unit
---@param friends Unit[]
---@param dt number
---@return CombatEvent? event Nil unless a friend was healed or got up
---@return Unit? blocker An enemy that is in the only way to the friend
function Healing:tend(healer, friends, dt)
	local patient = self:_choosePatient(healer, friends)
	healer:setPatient(patient)
	local target = patient or self:_nearestToFollow(healer, friends)

	-- Treating goes on while walking
	if patient and self:_canTreat(healer, patient) then
		return treat(healer, patient, dt)
	end

	-- A step under way is finished before anything else
	if not target or healer:getPath()[1] then
		return
	end

	if not self:_canTreat(healer, target) then
		return nil, self._navigator:stepTowards(healer, target)
	end
end

return Healing
