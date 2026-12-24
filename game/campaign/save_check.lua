local config = require("game.config.campaign")
local Agency = require("game.agency.agency")

--- Whether a save holds a campaign this game can play, before one is made of it
---@class SaveCheck
local SaveCheck = {}

--- Why a save can't be played, or nil if it can
---@param data table
---@return string?
function SaveCheck.problemWith(data)
	if data.version ~= config.saveVersion then
		return "the save is version " .. tostring(data.version)
	end
	for _, field in ipairs({ "nextId", "randomState", "playerId", "hope", "chaos" }) do
		if type(data[field]) ~= "number" then
			return "the save has no " .. field
		end
	end
	for _, field in ipairs({ "organisations", "people" }) do
		if type(data[field]) ~= "table" then
			return "the save has no " .. field
		end
	end
	if not data.organisations[data.playerId] then
		return "the save has no player's organisation"
	end

	return Agency.problemWith(data.agency)
end

return SaveCheck
