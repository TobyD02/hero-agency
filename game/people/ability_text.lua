--- What is said about an ability with its stat counted, wherever it is described
local AbilityText = {}

---@type table<AbilityResource, string>
AbilityText.resources = { stamina = "Stamina", focus = "Focus" }

---@type table<string, string> By AbilityKind, but for support, which is worded apart
local EFFECTS = { offensive = "Damage", defensive = "Avoid chance x", healing = "Health a second" }

---@param ability CharacterAbility
---@return string
function AbilityText.effect(ability)
	if ability.kind == "support" then
		return string.format("Draws enemies within %d tiles for %ds", ability.range, ability.strength)
	end
	return string.format("%s: %.1f", EFFECTS[ability.kind], ability.strength)
end

---@param ability CharacterAbility
---@return string
function AbilityText.cost(ability)
	return string.format("Costs %d %s", ability.cost, AbilityText.resources[ability.resource])
end

return AbilityText
