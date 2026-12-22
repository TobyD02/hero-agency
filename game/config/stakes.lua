--- What is at stake for the agency (`docs/CAMPAIGN.md`, Stakes)
return {
	startHope = 50,
	startChaos = 10,
	startMoney = 500,
	--- Hope and Chaos run from 0 to this
	mostHope = 100,
	mostChaos = 100,

	--- A won mission pays this much, times its difficulty squared
	payPerDifficultySquared = 100,

	--- How Hope and Chaos change, for each point of the call's difficulty
	won = { hope = 2, chaos = -2 },
	failed = { hope = -4, chaos = 4 },
	ignored = { hope = -2, chaos = 2 },
}
