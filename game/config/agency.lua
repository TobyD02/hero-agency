--- The agency's clock and the calls that come in (`docs/CAMPAIGN.md`, Calls)
return {
	--- In-game minutes in a real second at a speed of 1
	minutesPerSecond = 1,
	--- What the player can choose besides paused, as multiples of the normal rate
	speeds = { 1, 5, 20 },
	--- The hour of the day the clock starts at
	startHour = 8,

	--- The wait for the next call, in minutes, when there is no Chaos
	callIntervalMin = 4 * 60,
	callIntervalMax = 10 * 60,
	--- How much of that wait is left with the most Chaos
	chaoticIntervalShare = 0.5,
	--- How often one, two or three calls come in together, one against the other
	callsAtOnceWeights = { 50, 35, 15 },
	--- A call that would arrive beyond this is missed
	maxOpenCalls = 6,

	--- The wait before someone new is for hire, in minutes
	newcomerIntervalMin = 24 * 60,
	newcomerIntervalMax = 72 * 60,
	--- How often the team is paid, in minutes
	wageIntervalMinutes = 24 * 60,

	--- How often an ignored call or failed mission comes back one difficulty harder, out of 100
	comebackPercent = 50,
	--- The wait before it does, in minutes
	comebackDelayMin = 120,
	comebackDelayMax = 360,

	--- By difficulty, from 1: how long a call stays open, and how often it comes up next to the others
	--- with no Chaos (`calm`) and with the most (`chaotic`). In between, the chance slides from one to
	--- the other.
	---@type { hours: number, calm: integer, chaotic: integer }[]
	difficulties = {
		{ hours = 2, calm = 52, chaotic = 13 },
		{ hours = 4, calm = 26, chaotic = 19 },
		{ hours = 8, calm = 13, chaotic = 26 },
		{ hours = 16, calm = 6, chaotic = 26 },
		{ hours = 24, calm = 3, chaotic = 16 },
	},
}
