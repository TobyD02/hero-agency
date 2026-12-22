local look = require("game.config.look")
local GameTime = require("game.agency.game_time")

--- How someone on the team is now, in words
---@class PersonState
local PersonState = {}

--- What a hero who is not injured has left
---@param health number The share of it they have, from 0 to 1
---@return string
function PersonState.describeCondition(health)
	if health >= 1 then
		return "ready"
	end

	return string.format("health %d%%", health * 100)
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

	return PersonState.describeCondition(campaign:getHealthShare(person)), look.textColour
end

return PersonState
