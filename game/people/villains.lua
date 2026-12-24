local abilityContent = require("game.content.abilities")
local config = require("game.config.villains")
local Generator = require("game.people.generator")
local growthConfig = require("game.config.growth")
local Growth = require("game.people.growth")
local names = require("game.content.names")
local peopleConfig = require("game.config.people")
local Resources = require("game.people.resources")
local Roles = require("game.people.roles")
local statList = require("game.people.stats")

--- Makes villains: people with a role, at about the level of those sent against them
local Villains = {}

---@param role VillainRole
---@param random RandomInteger
---@return Stats
local function rollStats(role, random)
	local stats = {}
	for name, value in pairs(role.stats) do
		stats[name] = value
	end
	for _ = 1, config.sparePoints do
		local name = statList[random(1, #statList)].name
		stats[name] = stats[name] + 1
	end

	return stats
end

---@param role VillainRole
---@return AbilityId[]
local function startingAbilities(role)
	local abilities = {}
	for _, list in ipairs({ peopleConfig.basicAbilities, role.abilities }) do
		for _, id in ipairs(list) do
			table.insert(abilities, id)
		end
	end

	return abilities
end

--- Puts every unspent point into the stats the role grows in
---@param person Person
---@param role VillainRole
---@param random RandomInteger
local function spendPoints(person, role, random)
	-- In the stats' own order, so that a seed always gives the same
	local weighted = {}
	for _, stat in ipairs(statList) do
		for _ = 1, role.growth[stat.name] or 0 do
			table.insert(weighted, stat.name)
		end
	end

	while Growth.spend(person, weighted[random(1, #weighted)]) do
	end
end

--- Whether someone holds enough Stamina or Focus to ever use an ability
---@param person Person
---@param id AbilityId
---@return boolean
local function canUse(person, id)
	local stamina, _, focus = Resources.derive(person.stats)
	local ability = abilityContent[id]

	return ability.cost <= (ability.resource == "stamina" and stamina or focus)
end

--- The ability of an offer to take: the first of the role's kinds, or else the first they can use
---@param person Person
---@param roleId RoleId
---@param offer AbilityId[]
---@return AbilityId?
local function pick(person, roleId, offer)
	for _, kind in ipairs(Roles.get(roleId).kinds) do
		for _, id in ipairs(offer) do
			if abilityContent[id].kind == kind and canUse(person, id) then
				return id
			end
		end
	end
	for _, id in ipairs(offer) do
		if canUse(person, id) then
			return id
		end
	end
end

--- One villain for each role asked for, who share no first name with each other or with those taken,
--- while there are enough to go round
---@param roles RoleId[]
---@param squadLevel integer The average level of those they are up against
---@param random RandomInteger
---@param taken table<string, boolean> First names others have
---@return Person[]
function Villains.generate(roles, squadLevel, random, taken)
	local free = {}
	for _, name in ipairs(names.first) do
		if not taken[name] then
			table.insert(free, name)
		end
	end

	local firstNames, lastNames = {}, {}
	local people = {}
	for id, roleId in ipairs(roles) do
		local role = config.roles[roleId]
		local level = squadLevel + random(-config.levelSpread, config.levelSpread)
		level = math.max(1, math.min(growthConfig.mostLevel, level))

		---@type Person
		local person = {
			id = id,
			firstName = Generator.draw(firstNames, free, random),
			lastName = Generator.draw(lastNames, names.last, random),
			look = role.look,
			stats = rollStats(role, random),
			abilities = startingAbilities(role),
			level = 1,
			experience = 0,
			unspentPoints = 0,
			offers = {},
		}
		Growth.raise(person, level, random)
		spendPoints(person, role, random)
		while person.offers[1] do
			local choice = pick(person, roleId, person.offers[1])
			if not (choice and Growth.take(person, choice)) then
				Growth.decline(person)
			end
		end
		people[id] = person
	end

	return people
end

return Villains
