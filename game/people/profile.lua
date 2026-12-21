local characters = require("game.config.characters")
local config = require("game.config.people")

--- What an incident needs to play a person, worked out from who they are
---@class Profile : Character
---@field person Person
---@field healRate number
---@field blockReduction number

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
	local guard = math.min(config.mostGuard, strengthOf(config.guardPower, stats.constitution))

	return {
		person = person,
		health = stats.constitution * config.healthPerConstitution,
		speed = config.baseSpeed + stats.dexterity * config.speedPerDexterity,
		damage = strengthOf(config.punchPower, stats.strength),
		healRate = strengthOf(config.firstAidPower, stats.wisdom),
		blockReduction = guard / 100,
		attackInterval = characters.hero.attackInterval,
		sight = characters.hero.sight,
	}
end

return Profile
