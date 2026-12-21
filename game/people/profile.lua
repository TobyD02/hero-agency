local abilities = require("game.content.abilities")
local characters = require("game.config.characters")
local config = require("game.config.people")

--- What an incident needs to play a person, worked out from who they are
---@class Profile : Character
---@field person Person

local Profile = {}

---@param ability Ability
---@param stats Stats
---@return number
local function strengthOf(ability, stats)
	return ability.power * stats[ability.stat] / config.averageStat
end

--- What each kind of ability adds to a profile
---@type table<AbilityKind, fun(profile: Profile, ability: Ability, stats: Stats)>
local KINDS = {
	-- The strongest attack is the one used
	offensive = function(profile, ability, stats)
		local damage = strengthOf(ability, stats)
		if damage > profile.damage then
			profile.damage, profile.attackName = damage, ability.name
		end
	end,
	defensive = function(profile, ability)
		profile.guardedAvoidChance = math.min(config.mostGuardedAvoid, profile.avoidChance * ability.power)
	end,
	support = function(profile, ability, stats)
		profile.healRate, profile.healName = strengthOf(ability, stats), ability.name
	end,
}

---@param person Person
---@return Profile
function Profile.derive(person)
	local stats = person.stats
	local defence = math.max(stats.dexterity, (stats.strength + stats.constitution) / 2)

	---@type Profile
	local profile = {
		person = person,
		health = stats.constitution * config.healthPerConstitution,
		speed = config.baseSpeed + stats.dexterity * config.speedPerDexterity,
		damage = 0,
		attackName = "",
		avoidChance = math.min(config.mostAvoid, defence * config.avoidPerDefence),
		attackInterval = characters.hero.attackInterval,
		sight = characters.hero.sight,
	}
	for _, id in ipairs(person.abilities) do
		local ability = assert(abilities[id], "unknown ability")
		KINDS[ability.kind](profile, ability, stats)
	end

	return profile
end

return Profile
