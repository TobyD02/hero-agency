--- How heroes are generated, and what their stats come to in an incident
return {
	--- Each stat of a new hero before the spare points are spread among them at random
	startingStat = 8,
	sparePoints = 12,
	--- The stat at which an ability does exactly its power
	averageStat = 10,
	healthPerConstitution = 10,
	--- Tiles a second are this, plus the share of Dexterity below
	baseSpeed = 4,
	speedPerDexterity = 0.1,
	--- Health a punch takes off, by Strength
	punchPower = 12,
	--- Health a second restored by first aid, by Wisdom
	firstAidPower = 8,
	--- Per cent of each hit that blocking takes off, by Constitution, and the most it can
	guardPower = 50,
	mostGuard = 75,
	--- Sprite numbers a hero can have. They repeat only once every one is taken.
	looks = { 6, 4, 1 },
}
