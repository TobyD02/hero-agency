--- The roles a character can have. A role is a label and a set of default settings, suggested by
--- stats and abilities (`game/people/roles.lua`). It restricts nothing.

---@alias RoleId "tank"|"damage"|"healer"

---@class Role
---@field id RoleId
---@field label string
---@field stats StatName[] Those that suggest it, by their average
---@field kinds AbilityKind[] Each ability of these kinds beyond the basic ones suggests it
---@field needs AbilityKind? Not suggested without an ability of this kind beyond the basic ones
---@field priorities ActionPriorities What a character in it starts with
---@field cheapAttack boolean? Starts with its cheapest attack in use, not its strongest

---@type Role[] Where two are suggested as strongly, the first is
return {
	{
		id = "damage",
		label = "Damage",
		stats = { "strength", "dexterity" },
		kinds = { "offensive" },
		priorities = { revive = 1, heal = 2, attack = 3, save = 2 },
	},
	{
		id = "tank",
		label = "Tank",
		stats = { "constitution" },
		kinds = { "defensive", "support" },
		-- Block and attack level, so it guards between attacks
		priorities = { revive = 1, heal = 2, support = 1, block = 3, attack = 3, save = 2 },
	},
	{
		id = "healer",
		label = "Healer",
		stats = { "wisdom", "charisma" },
		kinds = { "healing" },
		needs = "healing",
		priorities = { revive = 1, heal = 2, attack = 4, save = 3 },
		cheapAttack = true,
	},
}
