local config = require("game.config.people")

--- How hurt a person is between missions, as a share from 0 to 1 of their most health, which comes
--- back as the agency's time passes. Focus is not kept: it is full again once a mission is over.
---@class Condition
---@field health number As it was at `at`
---@field at number In the agency's minutes

local Condition = {}

--- The share of a person's health they have now
---@param person Person
---@param now number Minutes
---@param timePercent integer? How long health takes to come back, of the usual
---@return number health From 0 to 1
function Condition.healthOf(person, now, timePercent)
	local condition = person.condition
	if not condition then
		return 1
	end

	local recovery = config.healthRecoveryMinutes * (timePercent or 100) / 100
	return math.min(1, condition.health + (now - condition.at) / recovery)
end

---@param person Person
---@param health number From 0 to 1
---@param now number Minutes
function Condition.record(person, health, now)
	person.condition = { health = health, at = now }
end

--- Makes a person fit and at full health at once
---@param person Person
function Condition.recover(person)
	person.condition = nil
	person.injuredUntil = nil
end

return Condition
