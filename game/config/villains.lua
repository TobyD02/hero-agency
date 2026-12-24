--- What sets generated villains apart from heroes (`docs/CAMPAIGN.md`, Starting values)

---@class VillainRole
---@field look integer Sprite number
---@field stats Stats At level 1, before the spare points
---@field growth table<StatName, integer> How often a level's stat point goes to each, one against the other
---@field abilities AbilityId[] Beyond the basic ones, at level 1
---@field reaction Reaction What it does when attacked. No villain flees.

---@class VillainBoss Who the boss is, and how much more it has than its stats give
---@field role RoleId
---@field look integer
---@field baseSpeed number
---@field healthScale number
---@field extraDamage number Added to each of its attacks
---@field extraAvoid number Added to the chance of avoiding a hit

return {
	--- A villain's level is the squad's average, or up to this many either side of it
	levelSpread = 1,
	--- Stat points spread at random at level 1
	sparePoints = 2,
	--- Tiles a second are this, plus the share of Dexterity that heroes get
	baseSpeed = 3,
	--- How much more Stamina they hold and get back than their low stats give, so they can keep fighting
	staminaScale = 1.75,
	--- How far one goes to treat a friend, in tiles of walking. It goes after any enemy it sees.
	treatWithin = 7,
	---@type Prey
	prey = { hurt = 4, exposed = 8, healer = 3, switch = 1.5 },
	maxTeamSize = 5,
	--- The roles of a team's members in order, starting again at the end. One or two are all DPS, so
	--- that small fights stay simple.
	---@type RoleId[]
	mix = { "dps", "dps", "tank", "scout", "healer" },
	---@type table<RoleId, VillainRole>
	roles = {
		dps = {
			look = 11,
			stats = { strength = 7, dexterity = 5, constitution = 5, intelligence = 4, wisdom = 4, charisma = 4 },
			growth = { strength = 4, dexterity = 3, constitution = 3 },
			reaction = "fight",
			abilities = {},
		},
		tank = {
			look = 12,
			stats = { strength = 6, dexterity = 3, constitution = 8, intelligence = 4, wisdom = 4, charisma = 4 },
			growth = { strength = 3, dexterity = 1, constitution = 5 },
			reaction = "fight",
			abilities = {},
		},
		healer = {
			look = 10,
			stats = { strength = 5, dexterity = 5, constitution = 4, intelligence = 4, wisdom = 8, charisma = 7 },
			growth = { wisdom = 4, charisma = 3, constitution = 3 },
			reaction = "ignore",
			abilities = { "bandage", "embolden" },
		},
		scout = {
			look = 9,
			stats = { strength = 6, dexterity = 8, constitution = 4, intelligence = 4, wisdom = 5, charisma = 4 },
			growth = { dexterity = 4, strength = 3, constitution = 2, wisdom = 1 },
			reaction = "fight",
			abilities = { "shadow_walk" },
		},
	},
	---@type VillainBoss
	boss = {
		role = "dps",
		look = 14,
		baseSpeed = 2.5,
		healthScale = 6,
		extraDamage = 6,
		extraAvoid = 0.03,
	},
}
