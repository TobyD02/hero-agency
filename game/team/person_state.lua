local look = require("game.config.look")
local GameTime = require("game.agency.game_time")

--- How someone on the team is now, in words
---@class PersonState
local PersonState = {}

--- What a hero who is not injured has left
---@param shares { health: number, focus: number }
---@return string
function PersonState.describeCondition(shares)
	if shares.health >= 1 and shares.focus >= 1 then
		return "ready"
	end

	return string.format("health %d%%, Focus %d%%", shares.health * 100, shares.focus * 100)
end

---@param campaign Campaign
---@param person Person
---@return string words
---@return Colour colour
function PersonState.describe(campaign, person)
	local left = campaign:getInjuryLeft(person)
	if left > 0 then
		return "injured, " .. GameTime.length(left), look.dangerColour
	end

	return PersonState.describeCondition(campaign:getCondition(person)), look.textColour
end

return PersonState
