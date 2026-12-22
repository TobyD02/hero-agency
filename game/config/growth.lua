--- How heroes grow (`docs/CAMPAIGN.md`, Starting values)
return {
	mostLevel = 20,
	--- Reaching level 2 takes this much experience, and each level after it takes this many times the
	--- one before
	firstLevelExperience = 250,
	levelExperienceGrowth = 1.3,
	--- What a mission gives, shared among those on it
	villainExperience = 50,
	civilianExperience = 100,
	--- The share kept by a failed mission, of what was earned before the incident that lost it
	failedExperienceShare = 0.5,
	--- Stat points a level gives
	pointsPerLevel = 2,
	--- The levels that offer a new ability, and how many there are to choose from
	offerLevels = { [5] = true, [10] = true, [15] = true, [20] = true },
	offerSize = 2,
}
