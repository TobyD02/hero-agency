--- How heroes are generated, and what their stats come to in an incident
return {
	--- Each stat of a new hero before the spare points are spread among them at random
	startingStat = 8,
	sparePoints = 12,
	--- The stat at which an ability does exactly its power
	averageStat = 10,
	healthPerConstitution = 10,
	--- Focus held, and coming back each second, for each point of the average of the six stats
	focusPerAverageStat = 10,
	focusRecoveryPerAverageStat = 0.6,
	--- Tiles a second are this, plus the share of Dexterity below
	baseSpeed = 4,
	speedPerDexterity = 0.1,
	--- Every hero has the basic abilities, and some of the others at random: from the fewest to the
	--- most, never the same one twice
	basicAbilities = { "basic_strike", "guard", "first_aid" },
	abilityChoices = {
		"jab", "punch", "shock_palm", "haymaker",
		"parry", "iron_guard", "stone_skin",
		"bandage", "field_medicine", "mending_touch",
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
