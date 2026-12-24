--- How heroes are generated, and what their stats come to in an incident
return {
	--- Each stat of a new hero before the spare points are spread among them at random
	startingStat = 8,
	sparePoints = 12,
	--- The stat at which an ability does exactly its power
	averageStat = 10,
	--- How many points of a stat an ability beyond the basic ones counts for in suggesting a role
	roleAbilityWorth = 3,
	healthPerConstitution = 10,
	--- What share of each stat makes up stealth and perception
	---@type table<StatName, number>
	stealthStats = { dexterity = 0.75, intelligence = 0.25 },
	---@type table<StatName, number>
	perceptionStats = { wisdom = 1 },
	--- Stamina held, and coming back each second, for each point of the average of these stats
	staminaStats = { "strength", "dexterity", "constitution" },
	staminaPerAverageStat = 10,
	staminaRecoveryPerAverageStat = 0.6,
	--- Focus held for each point of the average of these stats. None comes back during an incident.
	focusStats = { "intelligence", "wisdom", "charisma" },
	focusPerAverageStat = 40,
	--- Minutes of the agency's time for health to come back from nothing to full
	healthRecoveryMinutes = 24 * 60,
	--- Tiles a second are this, plus the share of Dexterity below
	baseSpeed = 4,
	speedPerDexterity = 0.1,
	--- Every hero has the basic abilities, and some of the others at random: from the fewest to the
	--- most, never the same one twice
	basicAbilities = { "basic_strike", "guard", "first_aid", "taunt" },
	--- Abilities there once were, which someone saved with one forgets
	---@type table<string, boolean>
	retiredAbilities = { basic_sneak = true },
	abilityChoices = {
		"jab", "punch", "shock_palm", "haymaker",
		"parry", "iron_guard", "stone_skin",
		"bandage", "field_medicine", "mending_touch",
		"goad", "war_cry",
		"embolden", "quicken", "fortify", "clarity", "insight", "inspire",
		"shadow_walk", "vanish",
	},
	fewestExtraAbilities = 1,
	mostExtraAbilities = 3,
	--- Chance of avoiding a hit for each point of defence, and the most it can come to. Defence is
	--- the better of Dexterity and the average of Strength and Constitution.
	avoidPerDefence = 0.015,
	mostAvoid = 0.5,
	--- The most the chance can come to while guarding
	mostGuardedAvoid = 0.75,
	--- Sprite numbers a hero can have. They repeat only once every one is taken.
	looks = { 6, 4, 1 },
}
