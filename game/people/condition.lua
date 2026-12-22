local config = require("game.config.people")

--- How worn a person is between missions, as shares from 0 to 1 of their most health and Focus. Both
--- come back as the agency's time passes.
---@class Condition
---@field health number As it was at `at`
---@field focus number As it was at `at`
---@field at number In the agency's minutes

local Condition = {}

--- What is left of a person's health and Focus now
---@param person Person
---@param now number Minutes
---@return number health From 0 to 1
---@return number focus From 0 to 1
function Condition.sharesOf(person, now)
	local condition = person.condition
	if not condition then
		return 1, 1
	end

	local passed = now - condition.at
	return math.min(1, condition.health + passed / config.healthRecoveryMinutes),
		math.min(1, condition.focus + passed / config.focusRecoveryMinutes)
end

---@param person Person
---@param health number From 0 to 1
---@param focus number From 0 to 1
---@param now number Minutes
function Condition.record(person, health, focus, now)
	person.condition = { health = health, focus = focus, at = now }
end

return Condition
