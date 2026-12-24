--- What is said about an ability with its stat counted, wherever it is described
local AbilityText = {}

---@type table<AbilityResource, string>
AbilityText.resources = { stamina = "Stamina", focus = "Focus" }

---@type table<string, string> By AbilityKind, but for support, buffs and sneaking, which are worded apart
local EFFECTS = { offensive = "Damage", defensive = "Avoid chance x", healing = "Health restored" }

---@param ability CharacterAbility
---@return string
function AbilityText.effect(ability)
	if ability.kind == "support" then
		return string.format("Draws enemies within %d tiles for %ds", ability.range, ability.strength)
	end
	if ability.kind == "buff" then
		local stat = ability.boost:gsub("^%l", string.upper)
		return string.format("+%d %s for %ds, within %d tiles", ability.strength, stat, ability.duration, ability.range)
	end
	if ability.kind == "sneak" then
		return string.format("+%d stealth for %ds, walking slower", ability.strength, ability.duration)
	end
	return string.format("%s: %.1f", EFFECTS[ability.kind], ability.strength)
end

---@param ability CharacterAbility
---@return string
function AbilityText.cost(ability)
	return string.format("Costs %d %s", ability.cost, AbilityText.resources[ability.resource])
end

---@param ability CharacterAbility
---@return string
function AbilityText.cooldown(ability)
	local after = ability.kind == "defensive" and " after stopping a hit" or ""
	return string.format("Cooldown %gs%s", ability.cooldown, after)
end

return AbilityText
