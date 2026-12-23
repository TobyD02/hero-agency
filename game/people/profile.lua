local abilities = require("game.content.abilities")
local characters = require("game.config.characters")
local config = require("game.config.people")
local Defence = require("game.people.defence")
local Resources = require("game.people.resources")
local Roles = require("game.people.roles")

--- What an incident needs to play a person, worked out from who they are
---@class Profile : Character
---@field person Person

local Profile = {}

--- An ability with its stat already counted
---@param id AbilityId
---@param stats Stats
---@return CharacterAbility
local function workOut(id, stats)
	local ability = assert(abilities[id], "unknown ability")
	local strength = ability.power
	if ability.stat then
		strength = ability.power * stats[ability.stat] / config.averageStat
	end
	if ability.kind == "buff" then
		-- Stats are whole numbers
		strength = math.floor(strength + 0.5)
	end

	return {
		id = id,
		name = ability.name,
		kind = ability.kind,
		strength = strength,
		range = ability.range,
		stat = ability.stat,
		boost = ability.boost,
		duration = ability.duration,
		resource = ability.resource,
		cost = ability.cost,
		cooldown = ability.cooldown,
	}
end

--- The offensive ability that takes the least to use
---@param known CharacterAbility[]
---@return AbilityId?
local function cheapestAttack(known)
	local best
	for _, ability in ipairs(known) do
		if ability.kind == "offensive" and (not best or ability.cost < best.cost) then
			best = ability
		end
	end

	return best and best.id
end

---@param person Person
---@param roleId RoleId? The role they are played in, if not the one their stats and abilities suggest
---@return Profile
function Profile.derive(person, roleId)
	local stats = person.stats
	local stamina, staminaRecovery, focus = Resources.derive(stats)

	local known = {}
	for index, id in ipairs(person.abilities) do
		known[index] = workOut(id, stats)
	end

	local role = roleId and Roles.get(roleId) or Roles.suggest(stats, person.abilities)
	local priorities, buff = Roles.start(role, known)

	---@type Profile
	return {
		person = person,
		stats = stats,
		health = stats.constitution * config.healthPerConstitution,
		stamina = stamina,
		staminaRecovery = staminaRecovery,
		focus = focus,
		speed = config.baseSpeed + stats.dexterity * config.speedPerDexterity,
		avoidChance = Defence.avoidChance(stats),
		treatWithin = characters.hero.treatWithin,
		abilities = known,
		priorities = priorities,
		reaction = role.reaction,
		support = buff,
		role = role.id,
		attack = role.cheapAttack and cheapestAttack(known) or nil,
	}
end

return Profile
