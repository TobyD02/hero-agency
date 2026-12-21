local characters = require("game.config.characters")
local config = require("game.config.people")

--- What an incident needs to play a person, worked out from who they are
---@class Profile : Character
---@field person Person
---@field healRate number
---@field guardedAvoidChance number

local Profile = {}

---@param power number
---@param stat integer
---@return number
local function strengthOf(power, stat)
	return power * stat / config.averageStat
end

---@param person Person
---@return Profile
function Profile.derive(person)
	local stats = person.stats
	local defence = math.max(stats.dexterity, (stats.strength + stats.constitution) / 2)
	local avoid = defence * config.avoidPerDefence

	return {
		person = person,
		health = stats.constitution * config.healthPerConstitution,
		speed = config.baseSpeed + stats.dexterity * config.speedPerDexterity,
		damage = strengthOf(config.punchPower, stats.strength),
		healRate = strengthOf(config.firstAidPower, stats.wisdom),
		avoidChance = math.min(config.mostAvoid, avoid),
		guardedAvoidChance = math.min(config.mostGuardedAvoid, avoid * config.guardMultiplier),
		attackInterval = characters.hero.attackInterval,
		sight = characters.hero.sight,
	}
end

return Profile
