--- What is said about an ability with its stat counted, wherever it is described
local AbilityText = {}

---@type table<AbilityResource, string>
AbilityText.resources = { stamina = "Stamina", focus = "Focus" }

---@type table<AbilityKind, string>
local EFFECTS = { offensive = "Damage", defensive = "Avoid chance x", support = "Health a second" }

---@param ability CharacterAbility
---@return string
function AbilityText.effect(ability)
	return string.format("%s: %.1f", EFFECTS[ability.kind], ability.strength)
end

---@param ability CharacterAbility
---@return string
function AbilityText.cost(ability)
	return string.format("Costs %d %s", ability.cost, AbilityText.resources[ability.resource])
end

return AbilityText
