local abilities = require("game.content.abilities")
local characters = require("game.config.characters")
local config = require("game.config.people")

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

	return { id = id, name = ability.name, kind = ability.kind, strength = strength }
end

---@param person Person
---@return Profile
function Profile.derive(person)
	local stats = person.stats
	local defence = math.max(stats.dexterity, (stats.strength + stats.constitution) / 2)

	local known = {}
	for index, id in ipairs(person.abilities) do
		known[index] = workOut(id, stats)
	end

	---@type Profile
	return {
		person = person,
		health = stats.constitution * config.healthPerConstitution,
		speed = config.baseSpeed + stats.dexterity * config.speedPerDexterity,
		avoidChance = math.min(config.mostAvoid, defence * config.avoidPerDefence),
		attackInterval = characters.hero.attackInterval,
		sight = characters.hero.sight,
		abilities = known,
	}
end

return Profile
