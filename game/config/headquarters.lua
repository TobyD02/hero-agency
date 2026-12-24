--- The agency's building and its upgrades (`docs/DESIGN.md`, Headquarters and size)

---@class UpgradeLevel What an upgrade does at a level, and what it takes to get to it. Each upgrade
--- has its own effects, so only those of its own are set.
---@field cost integer? Money to get to this level, from the one below
---@field hours integer? In-game hours it takes
---@field heroes integer? Quarters: how many the team can hold
---@field timePercent integer? Infirmary: how long injuries and health coming back take, of the usual
---@field experiencePercent integer? Training room: what a mission gives, of the usual
---@field lastsPercent integer? Dispatch radio: how long a new call stays open, of the usual
---@field calls integer? Dispatch radio: how many calls can be open at once

---@class Move What it takes to move to a building, from the one below
---@field cost integer
---@field hours integer
---@field levels integer The upgrade levels needed, of all the upgrades together

return {
	--- The building a campaign starts in, which is the most level its upgrades can have
	startBuilding = 1,

	--- By the size moved to
	---@type table<integer, Move>
	moves = {
		[2] = { cost = 1000, hours = 24, levels = 3 },
		[3] = { cost = 4000, hours = 48, levels = 6 },
		[4] = { cost = 10000, hours = 72, levels = 9 },
		[5] = { cost = 25000, hours = 120, levels = 12 },
	},

	--- By upgrade, then by level from 0
	---@type table<UpgradeId, table<integer, UpgradeLevel>>
	levels = {
		quarters = {
			[0] = { heroes = 2 },
			{ cost = 200, hours = 8, heroes = 4 },
			{ cost = 600, hours = 16, heroes = 6 },
			{ cost = 1500, hours = 24, heroes = 9 },
			{ cost = 3000, hours = 48, heroes = 12 },
			{ cost = 6000, hours = 72, heroes = 16 },
		},
		infirmary = {
			[0] = { timePercent = 100 },
			{ cost = 200, hours = 8, timePercent = 88 },
			{ cost = 600, hours = 16, timePercent = 76 },
			{ cost = 1500, hours = 24, timePercent = 64 },
			{ cost = 3000, hours = 48, timePercent = 52 },
			{ cost = 6000, hours = 72, timePercent = 40 },
		},
		training = {
			[0] = { experiencePercent = 100 },
			{ cost = 200, hours = 8, experiencePercent = 110 },
			{ cost = 600, hours = 16, experiencePercent = 120 },
			{ cost = 1500, hours = 24, experiencePercent = 130 },
			{ cost = 3000, hours = 48, experiencePercent = 140 },
			{ cost = 6000, hours = 72, experiencePercent = 150 },
		},
		radio = {
			[0] = { lastsPercent = 100, calls = 4 },
			{ cost = 200, hours = 8, lastsPercent = 115, calls = 5 },
			{ cost = 600, hours = 16, lastsPercent = 130, calls = 6 },
			{ cost = 1500, hours = 24, lastsPercent = 145, calls = 7 },
			{ cost = 3000, hours = 48, lastsPercent = 160, calls = 8 },
			{ cost = 6000, hours = 72, lastsPercent = 175, calls = 9 },
		},
	},
}
