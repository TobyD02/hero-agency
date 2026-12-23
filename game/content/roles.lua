--- The roles a character can have. A role is a label and a set of default settings, suggested by
--- stats and abilities (`game/people/roles.lua`). It restricts nothing.

---@alias RoleId "tank"|"dps"|"healer"|"scout"

---@class Role
---@field id RoleId
---@field label string
---@field stats StatName[] Those that suggest it, by their average
---@field kinds AbilityKind[] Each ability of these kinds beyond the basic ones suggests it
---@field needs AbilityKind? Not suggested without an ability of this kind beyond the basic ones
---@field priorities ActionPriorities What a character in it starts with
---@field reaction Reaction What one starts doing when attacked
---@field former ActionPriorities? What it started with before, which a saved hero left so gives up
---@field buffs integer? With a buff, starts using it, with support on this priority
---@field formerBuffs integer? What `buffs` was, given up along with `former`
---@field cheapAttack boolean? Starts with its cheapest attack in use, not its strongest

---@type Role[] Where two are suggested as strongly, the first is
return {
	{
		id = "dps",
		label = "DPS",
		stats = { "strength", "dexterity" },
		kinds = { "offensive" },
		priorities = { save = 1, attack = 2, revive = 3, heal = 3, explore = 4 },
		reaction = "fight",
		former = { revive = 1, heal = 2, attack = 3, save = 2 },
		buffs = 2,
		formerBuffs = 3,
	},
	{
		id = "tank",
		label = "Tank",
		stats = { "constitution" },
		kinds = { "defensive", "support" },
		-- Block and attack level, so it guards between attacks
		priorities = { support = 1, save = 1, block = 2, attack = 2, revive = 3, heal = 3, explore = 4 },
		reaction = "fight",
		former = { revive = 1, heal = 2, block = 3, attack = 3, save = 2 },
	},
	{
		id = "healer",
		label = "Healer",
		stats = { "wisdom", "charisma" },
		kinds = { "healing", "buff" },
		needs = "healing",
		priorities = { revive = 1, heal = 2, attack = 4, save = 3, explore = 4 },
		reaction = "flee",
		buffs = 3,
		cheapAttack = true,
	},
	{
		id = "scout",
		label = "Scout",
		stats = { "dexterity" },
		kinds = { "sneak" },
		needs = "sneak",
		-- Fighting comes last, so it carries on exploring past enemies
		priorities = { revive = 1, heal = 2, attack = 4, save = 3, explore = 2 },
		reaction = "flee",
		buffs = 3,
	},
}
