local AbilityText = require("game.people.ability_text")
local Roles = require("game.people.roles")
local statList = require("game.people.stats")

--- Everything about a hero in an incident, in words
local HeroSheet = {}

--- The abilities listed together, under a heading
---@type { heading: string, kinds: table<AbilityKind, boolean> }[]
local GROUPS = {
	{ heading = "Fighting", kinds = { offensive = true, defensive = true } },
	{ heading = "Support", kinds = { healing = true, support = true, buff = true } },
	{ heading = "Sneaking", kinds = { sneak = true } },
}
--- How many stats go on a line
local STATS_PER_LINE = 3

---@param member SquadMember
---@return string name Their full name and role
function HeroSheet.title(member)
	local person = member.profile.person
	return string.format("%s %s, %s", person.firstName, person.lastName, Roles.get(member.profile.role).label)
end

---@param hero Unit
---@param member SquadMember The one the hero is playing
---@return string
function HeroSheet.describe(hero, member)
	local person = member.profile.person
	local lines = {
		HeroSheet.title(member),
		"Level " .. person.level,
		"",
		string.format("Health %d / %d", hero:getHealth(), hero:getMaxHealth()),
	}
	for _, resource in ipairs({ "stamina", "focus" }) do
		local pool = hero:getEnergy():getPool(resource)
		table.insert(lines, string.format("%s %d / %d", AbilityText.resources[resource], pool:get(), pool:getMost()))
	end
	table.insert(lines, string.format("Avoids %d%% of hits", hero:getAvoidChance() * 100))
	local attributes = hero:getAttributes()
	table.insert(lines, string.format("Stealth %d   Perception %d", attributes:getStealth(), attributes:getPerception()))
	table.insert(lines, "")

	local stats = {}
	for index, stat in ipairs(statList) do
		local bonus = hero:getAttributes():getBonus(stat.name)
		local added = bonus > 0 and "+" .. bonus or ""
		table.insert(stats, stat.short .. " " .. person.stats[stat.name] .. added)
		if index % STATS_PER_LINE == 0 then
			table.insert(lines, table.concat(stats, "   "))
			stats = {}
		end
	end

	for _, group in ipairs(GROUPS) do
		table.insert(lines, "")
		table.insert(lines, group.heading)
		for _, known in ipairs(hero:getLoadout():getAll()) do
			local ability = hero:getAttributes():boost(known)
			if group.kinds[ability.kind] then
				table.insert(lines, ability.name .. ": " .. AbilityText.effect(ability) .. ". " .. AbilityText.cost(ability))
			end
		end
	end

	return table.concat(lines, "\n")
end

return HeroSheet
