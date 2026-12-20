---@class RescueRating
---@field share number The least share saved that earns it
---@field label string

--- How incidents play, apart from the characters in them
return {
	--- Health a healing unit restores each second
	healRate = 8,
	--- Share of the damage that a blocking unit does not take
	blockReduction = 0.5,
	--- How much more damaged a friend must be for a healer to leave the one it is seeing to
	healerSwitchMargin = 10,
	--- How fast time passes while slowed, compared with real time
	slowTimeScale = 0.25,
	--- Seconds a hero takes to save a civilian
	saveTime = 4,
	--- Seconds a rescue lasts
	rescueTimeLimit = 60,
	--- Share of the civilians that must be saved for a rescue to be won
	rescuePassShare = 0.5,
	--- What a rescue is called by the share of civilians saved: the first one reached, best first
	---@type RescueRating[]
	rescueRatings = {
		{ share = 1, label = "Perfect" },
		{ share = 0.75, label = "Great" },
		{ share = 0.5, label = "Fair" },
		{ share = 0.25, label = "Poor" },
		{ share = 0, label = "Disaster" },
	},
}
