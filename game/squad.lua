local class = require("core.class")
local Log = require("core.log")
local config = require("game.config.mission")

---@class HeroState How a hero comes out of a mission
---@field id integer
---@field health number From 0, which is down, to 1

---@class SquadMember
---@field profile Profile
---@field health number None left means down
---@field focus number

--- The heroes on a mission, and the health and Focus they carry between incidents
---@class Squad
---@field _members SquadMember[]
local Squad = class()

---@param profiles Profile[]
---@param healthShares number[]? The share of their health each starts with, or all of it
---@return Squad
function Squad.new(profiles, healthShares)
	local members = {}
	for index, profile in ipairs(profiles) do
		local share = healthShares and healthShares[index] or 1
		members[index] = { profile = profile, health = profile.health * share, focus = profile.focus }
	end

	local self = setmetatable({ _members = members }, Squad)
	return self --[[@as Squad]]
end

---@param self Squad
---@return SquadMember[]
function Squad:getMembers()
	return self._members
end

--- The average of the members' levels, rounded, those that are down included
---@param self Squad
---@return integer
function Squad:getLevel()
	local total = 0
	for _, member in ipairs(self._members) do
		total = total + member.profile.person.level
	end

	return math.floor(total / #self._members + 0.5)
end

--- Refills every member's Focus and gives back part of their health, reviving those that are down
---@param self Squad
function Squad:resupply()
	for _, member in ipairs(self._members) do
		local most = member.profile.health
		member.health = math.min(most, member.health + most * config.supplyHealShare)
		member.focus = member.profile.focus
	end
	Log.info("Squad resupplied")
end

--- The health each member has left, as a share of their most
---@param self Squad
---@return HeroState[]
function Squad:getStates()
	local states = {}
	for _, member in ipairs(self._members) do
		table.insert(states, {
			id = member.profile.person.id,
			health = member.health / member.profile.health,
		})
	end

	return states
end

--- Whether every member is down
---@param self Squad
---@return boolean
function Squad:isDown()
	for _, member in ipairs(self._members) do
		if member.health > 0 then
			return false
		end
	end

	return true
end

return Squad
