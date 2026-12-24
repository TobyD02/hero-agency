local class = require("core.class")
local Log = require("core.log")
local config = require("game.config.stakes")

--- The world's Hope and Chaos and the player's money, and how calls change them. It works on the
--- campaign's data, which is what is saved.
---@class Standings
---@field _data CampaignData
local Standings = class()

---@param data CampaignData
---@return Standings
function Standings.new(data)
	local self = setmetatable({ _data = data }, Standings)
	return self --[[@as Standings]]
end

---@param self Standings
---@return integer
function Standings:getHope()
	return self._data.hope
end

---@param self Standings
---@return integer
function Standings:getChaos()
	return self._data.chaos
end

---@param self Standings
---@return integer
function Standings:getMoney()
	return self._data.organisations[self._data.playerId].money
end

--- Without Hope the campaign is over
---@param self Standings
---@return boolean
function Standings:isHopeLost()
	return self._data.hope <= 0
end

--- Moves Hope and Chaos, neither past its limits
---@param self Standings
---@param hope integer
---@param chaos integer
function Standings:shift(hope, chaos)
	local data = self._data
	data.hope = math.max(0, math.min(config.mostHope, data.hope + hope))
	data.chaos = math.max(0, math.min(config.mostChaos, data.chaos + chaos))
	Log.info("Standings changed", { hope = data.hope, chaos = data.chaos, money = self:getMoney() })
end

---@param self Standings
---@param change { hope: integer, chaos: integer } For each point of difficulty
---@param difficulty integer
function Standings:_change(change, difficulty)
	self:shift(change.hope * difficulty, change.chaos * difficulty)
end

---@param self Standings
---@param amount integer
function Standings:addMoney(amount)
	local organisation = self._data.organisations[self._data.playerId]
	organisation.money = organisation.money + amount
	Log.info("Money added", { amount = amount, money = organisation.money })
end

---@param self Standings
---@param difficulty integer
function Standings:missionWon(difficulty)
	local organisation = self._data.organisations[self._data.playerId]
	organisation.money = organisation.money + config.payPerDifficultySquared * difficulty * difficulty
	self:_change(config.won, difficulty)
end

---@param self Standings
---@param difficulty integer
function Standings:missionFailed(difficulty)
	self:_change(config.failed, difficulty)
end

---@param self Standings
---@param difficulty integer
function Standings:callIgnored(difficulty)
	self:_change(config.ignored, difficulty)
end

return Standings
