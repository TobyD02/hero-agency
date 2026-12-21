--- The agency's clock and the calls that come in (`docs/CAMPAIGN.md`, Calls)
return {
	--- In-game minutes in a real second at a speed of 1
	minutesPerSecond = 1,
	--- What the player can choose besides paused, as multiples of the normal rate
	speeds = { 1, 5, 20 },
	--- The hour of the day the clock starts at
	startHour = 8,

	--- The wait for the next call, in minutes
	callIntervalMin = 60,
	callIntervalMax = 180,
	--- A call that would arrive beyond this is missed
	maxOpenCalls = 6,

	--- By difficulty, from 1: how long a call stays open, and how often it comes up next to the others
	---@type { hours: number, weight: integer }[]
	difficulties = {
		{ hours = 2, weight = 8 },
		{ hours = 4, weight = 5 },
		{ hours = 8, weight = 3 },
		{ hours = 16, weight = 2 },
		{ hours = 24, weight = 1 },
	},
}
