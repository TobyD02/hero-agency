local class = require("core.class")
local Boosts = require("game.incident.boosts")
local Sneaks = require("game.incident.sneaks")
local Taunts = require("game.incident.taunts")
local Threats = require("game.incident.threats")

--- What has been done to units that lasts a while: taunts, buffs, sneaking and being attacked
---@class Effects
---@field taunts Taunts
---@field boosts Boosts
---@field sneaks Sneaks
---@field threats Threats
local Effects = class()

---@return Effects
function Effects.new()
	local self = { taunts = Taunts.new(), boosts = Boosts.new(), sneaks = Sneaks.new(), threats = Threats.new() }
	return setmetatable(self, Effects) --[[@as Effects]]
end

--- Wears them off
---@param self Effects
---@param dt number
function Effects:update(dt)
	self.taunts:update(dt)
	self.boosts:update(dt)
	self.sneaks:update(dt)
	self.threats:update(dt)
end

return Effects
