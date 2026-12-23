local config = require("game.config.villains")
local peopleConfig = require("game.config.people")
local Profile = require("game.people.profile")

--- What an incident needs to play a villain: a profile as anyone's, with a villain's ways. They are
--- slower, go less far to treat a friend, pick easy prey, and neither save civilians, explore nor get each other
--- up, which would have one defeated twice.
local VillainProfile = {}

--- Gives the boss what it has beyond its stats
---@param profile Profile
local function strengthen(profile)
	local boss = config.boss
	profile.health = profile.health * boss.healthScale
	profile.avoidChance = math.min(peopleConfig.mostAvoid, profile.avoidChance + boss.extraAvoid)
	for _, ability in ipairs(profile.abilities) do
		if ability.kind == "offensive" then
			ability.strength = ability.strength + boss.extraDamage
		end
	end
end

---@param person Person
---@param role RoleId
---@param isBoss boolean?
---@return Profile
function VillainProfile.derive(person, role, isBoss)
	local profile = Profile.derive(person, role)
	local baseSpeed = isBoss and config.boss.baseSpeed or config.baseSpeed
	profile.speed = baseSpeed + person.stats.dexterity * peopleConfig.speedPerDexterity
	profile.stamina = profile.stamina * config.staminaScale
	profile.staminaRecovery = profile.staminaRecovery * config.staminaScale
	profile.treatWithin = config.treatWithin
	profile.prey = config.prey
	profile.reaction = config.roles[role].reaction
	profile.priorities.revive, profile.priorities.save, profile.priorities.explore = nil, nil, nil
	if isBoss then
		strengthen(profile)
	end

	return profile
end

return VillainProfile
