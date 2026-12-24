--- The agency's clock and the calls that come in (`docs/CAMPAIGN.md`, Calls)
return {
	--- In-game minutes in a real second at a speed of 1
	minutesPerSecond = 1,
	--- What the player can choose besides paused, as multiples of the normal rate
	speeds = { 1, 5, 20 },
	--- The hour of the day the clock starts at
	startHour = 8,

	--- The wait for the next call, in minutes, when there is no Chaos, by the agency's size
	---@type { min: integer, max: integer }[]
	callIntervals = {
		{ min = 4 * 60, max = 10 * 60 },
		{ min = 4 * 60, max = 10 * 60 },
		{ min = 4 * 60, max = 10 * 60 },
		{ min = 4 * 60, max = 10 * 60 },
		{ min = 4 * 60, max = 10 * 60 },
	},
	--- How much of that wait is left with the most Chaos
	chaoticIntervalShare = 0.5,
	--- How often one, two or three calls come in together, one against the other
	callsAtOnceWeights = { 50, 35, 15 },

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

	--- How long a call stays open, by difficulty from 1
	---@type { hours: number }[]
	difficulties = {
		{ hours = 2 },
		{ hours = 4 },
		{ hours = 8 },
		{ hours = 16 },
		{ hours = 24 },
	},

	--- By the agency's size, how often each difficulty comes up next to the others, from 1, with no
	--- Chaos (`calm`) and with the most (`chaotic`). In between, the chance slides from one to the
	--- other. Each list adds up to 1000, of which what is beyond the size is at most 20.
	---@type { calm: integer[], chaotic: integer[] }[]
	sizes = {
		{ calm = { 985, 12, 2, 1, 0 }, chaotic = { 980, 16, 3, 1, 0 } },
		{ calm = { 650, 335, 12, 2, 1 }, chaotic = { 350, 630, 16, 3, 1 } },
		{ calm = { 540, 300, 145, 12, 3 }, chaotic = { 200, 300, 480, 16, 4 } },
		{ calm = { 500, 270, 150, 65, 15 }, chaotic = { 150, 220, 310, 300, 20 } },
		{ calm = { 520, 260, 130, 60, 30 }, chaotic = { 130, 190, 260, 260, 160 } },
	},
}
