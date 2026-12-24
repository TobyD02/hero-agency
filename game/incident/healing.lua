local class = require("core.class")
local config = require("game.config.incident")

--- The revive and heal actions: seeing to a friend who is down, or to one who is damaged. A hero's
--- own group comes first, and another's only if close by.
---@class Healing : Action
---@field _navigator Navigator
---@field _safeSide SafeSide
---@field _downed boolean Whether it is those who are down that it sees to
---@field _groups Groups The heroes'
local Healing = class()

---@param navigator Navigator
---@param safeSide SafeSide
---@param downed boolean
---@param groups Groups
---@return Healing
function Healing.new(navigator, safeSide, downed, groups)
	local self = { _navigator = navigator, _safeSide = safeSide, _downed = downed, _groups = groups }
	return setmetatable(self, Healing) --[[@as Healing]]
end

--- How badly a friend needs this action: 0 if there is nothing it can do for them
---@param self Healing
---@param healer Unit
---@param friend Unit
---@return number
function Healing:_needOf(healer, friend)
	if friend:isAlive() == self._downed then
		return 0
	end
	if self._downed then
		return friend:getMaxHealth()
	end

	-- One it could pay for, whether or not it has cooled down
	local ability = healer:getEnergy():getUsable("heal")
	-- Once started, it carries on until they are well
	local hurt = friend == healer:getPatient() or friend:getHealth() < friend:getMaxHealth() * config.healBelowShare
	if ability and ability.strength > 0 and hurt then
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

--- The friend near enough, seen or not, who needs this most, itself included, or the nearest of those
--- equally in need, taking one of another group only with none of its own. The one already being seen
--- to is kept unless another is much worse off.
---@param self Healing
---@param healer Unit
---@param friends Unit[]
---@param _enemies Unit[]
---@param inPassing boolean? Only those it can treat from where it is
---@return Unit?
function Healing:choose(healer, friends, _enemies, inPassing)
	local current = healer:getPatient()
	local best, bestNeed, bestLength, bestOwn = nil, 0, math.huge, false
	local currentNeed, currentOwn
	local within = healer:getAttributes():getCharacter().treatWithin

	for _, friend in ipairs(friends) do
		local need = self:_needOf(healer, friend)

		if need > 0 and (not inPassing or self:_canTreat(healer, friend)) then
			local own = self._groups:isOwnConcern(healer, friend)
			local limit = own and within or math.min(within, config.healOtherGroupWithin)
			local length = self._navigator:walkingDistance(healer, friend, limit)

			if length then
				if friend == current then
					currentNeed, currentOwn = need, own
				end
				local needier = need > bestNeed or (need == bestNeed and length < bestLength)
				if (own and not bestOwn) or (own == bestOwn and needier) then
					best, bestNeed, bestLength, bestOwn = friend, need, length, own
				end
			end
		end
	end

	-- One use lowers a need by as much as it restores, which is no reason to leave
	local ability = healer:getEnergy():getUsable("heal")
	local margin = config.healerSwitchMargin + (ability and ability.strength or 0)
	if currentNeed and currentOwn == bestOwn and bestNeed - currentNeed < margin then
		return current
	end

	return best
end

--- The nearest friend who is not supporting, however far, for a healer with nobody to see to: one of
--- its own group if there is one
---@param self Healing
---@param healer Unit
---@param friends Unit[]
---@return Unit?
function Healing:nearestToFollow(healer, friends)
	local best, bestLength, bestOwn = nil, math.huge, false
	local group = self._groups:numberOf(healer)

	for _, friend in ipairs(friends) do
		if friend ~= healer and friend:isAlive() and not friend:getTactics():isHoldingBack() then
			local own = self._groups:numberOf(friend) == group
			local limit = own and not bestOwn and math.huge or bestLength
			local length = (own or not bestOwn) and self._navigator:walkingDistance(healer, friend, limit)
			if length and (length < bestLength or (own and not bestOwn)) then
				best, bestLength, bestOwn = friend, length, own
			end
		end
	end

	return best
end

--- Gives a downed patient one use of first aid, or restores some of a damaged one's health
---@param healer Unit
---@param patient Unit
---@return CombatEvent? event Nil unless something came of it
local function treat(healer, patient)
	-- Cooling down, or too little to pay for it, means waiting
	local ability = healer:getEnergy():getReady("heal")
	if not ability then
		return
	end
	local damaged = patient:getHealth() < patient:getMaxHealth() and ability.strength > 0
	if patient:isAlive() and not damaged then
		return
	end
	healer:getEnergy():use(ability)

	local kind, amount = "heal", 0
	if not patient:isAlive() then
		if patient:tendDowned() then
			kind, amount = "revive", patient:getHealth()
		end
	else
		amount = patient:heal(ability.strength)
	end

	if amount > 0 then
		return { kind = kind, by = healer, target = patient, ability = ability.name, amount = amount }
	end
end

--- Treats the patient if next to them, even while walking, going to the side of them away from the
--- enemies
---@param self Healing
---@param healer Unit
---@param patient Unit
---@param _friends Unit[]
---@param enemies Unit[]
---@return CombatEvent? event Nil unless a friend was healed or got up
---@return Unit? blocker An enemy that is in the only way to the friend
function Healing:perform(healer, patient, _friends, enemies)
	healer:setPatient(patient)

	local event
	local inReach = self:_canTreat(healer, patient)
	if inReach then
		event = treat(healer, patient)
		if event and event.kind == "revive" then
			self._navigator:stepAside(patient)
		end
	end

	-- A step under way is finished before anything else
	if patient ~= healer and not healer:getPath()[1] then
		if not self._safeSide:approach(healer, patient, enemies) and not inReach then
			return event, self._navigator:stepTowards(healer, patient)
		end
	end

	return event
end

return Healing
