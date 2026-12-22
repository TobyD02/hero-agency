local abilities = require("game.content.abilities")
local characters = require("game.config.characters")
local config = require("game.config.people")
local Resources = require("game.people.resources")
local Roles = require("game.people.roles")

--- What an incident needs to play a person, worked out from who they are
---@class Profile : Character
---@field person Person
---@field role RoleId The one their stats and abilities suggest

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

	return { id = id, name = ability.name, kind = ability.kind, strength = strength, range = ability.range, resource = ability.resource, cost = ability.cost }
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
---@return Profile
function Profile.derive(person)
	local stats = person.stats
	local defence = math.max(stats.dexterity, (stats.strength + stats.constitution) / 2)

	local stamina, staminaRecovery, focus = Resources.derive(stats)

	local known = {}
	for index, id in ipairs(person.abilities) do
		known[index] = workOut(id, stats)
	end

	local role = Roles.suggest(stats, person.abilities)

	---@type Profile
	return {
		person = person,
		health = stats.constitution * config.healthPerConstitution,
		stamina = stamina,
		staminaRecovery = staminaRecovery,
		focus = focus,
		speed = config.baseSpeed + stats.dexterity * config.speedPerDexterity,
		avoidChance = math.min(config.mostAvoid, defence * config.avoidPerDefence),
		attackInterval = characters.hero.attackInterval,
		sight = characters.hero.sight,
		abilities = known,
		priorities = role.priorities,
		role = role.id,
		attack = role.cheapAttack and cheapestAttack(known) or nil,
	}
end

return Profile
