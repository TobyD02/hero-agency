--- How heroes grow (`docs/CAMPAIGN.md`, Starting values)
return {
	mostLevel = 20,
	--- Reaching the next level takes this, times the current level
	experiencePerLevel = 100,
	--- Stat points a level gives
	pointsPerLevel = 2,
	--- The levels that offer a new ability, and how many there are to choose from
	offerLevels = { [5] = true, [10] = true, [15] = true, [20] = true },
	offerSize = 2,
}
