local class = require("core.class")
local Boosts = require("game.incident.boosts")
local Sneaks = require("game.incident.sneaks")
local Taunts = require("game.incident.taunts")

--- What has been done to units that lasts a while: taunts, buffs and sneaking
---@class Effects
---@field taunts Taunts
---@field boosts Boosts
---@field sneaks Sneaks
local Effects = class()

---@return Effects
function Effects.new()
	return setmetatable({ taunts = Taunts.new(), boosts = Boosts.new(), sneaks = Sneaks.new() }, Effects) --[[@as Effects]]
end

--- Wears them off
---@param self Effects
---@param dt number
function Effects:update(dt)
	self.taunts:update(dt)
	self.boosts:update(dt)
	self.sneaks:update(dt)
end

return Effects
