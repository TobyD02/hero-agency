---@class RescueRating
---@field share number The least share saved that earns it
---@field label string
---@field bonus integer Points added for it

--- What a mission's score is made of
return {
	villainPoints = 50,
	civilianPoints = 100,
	--- What a rescue is called by the share of civilians saved: the first one reached, best first
	---@type RescueRating[]
	rescueRatings = {
		{ share = 1, label = "Perfect", bonus = 1000 },
		{ share = 0.75, label = "Great", bonus = 500 },
		{ share = 0.5, label = "Fair", bonus = 250 },
		{ share = 0.25, label = "Poor", bonus = 0 },
		{ share = 0, label = "Disaster", bonus = 0 },
	},
}
