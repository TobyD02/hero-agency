local class = require("core.class")
local Log = require("core.log")
local config = require("game.config.mission")

---@class HeroState How a hero comes out of a mission
---@field id integer
---@field health number From 0, which is down, to 1
---@field focus number From 0 to 1

---@class SquadMember
---@field profile Profile
---@field health number None left means down
---@field focus number

--- The heroes on a mission, and the health and Focus they carry between incidents
---@class Squad
---@field _members SquadMember[]
local Squad = class()

---@param profiles Profile[]
---@param conditions { health: number, focus: number }[]? Shares each starts with, or full
---@return Squad
function Squad.new(profiles, conditions)
	local members = {}
	for index, profile in ipairs(profiles) do
		local shares = conditions and conditions[index] or { health = 1, focus = 1 }
		members[index] = { profile = profile, health = profile.health * shares.health, focus = profile.focus * shares.focus }
	end

	local self = setmetatable({ _members = members }, Squad)
	return self --[[@as Squad]]
end

---@param self Squad
---@return SquadMember[]
function Squad:getMembers()
	return self._members
end

--- Gives every member back part of their health and Focus, reviving those that are down
---@param self Squad
function Squad:resupply()
	for _, member in ipairs(self._members) do
		local most = member.profile.health
		member.health = math.min(most, member.health + most * config.supplyHealShare)
		local mostFocus = member.profile.focus
		member.focus = math.min(mostFocus, member.focus + mostFocus * config.supplyFocusShare)
	end
	Log.info("Squad resupplied")
end

--- What each member has left, as shares of their most
---@param self Squad
---@return HeroState[]
function Squad:getStates()
	local states = {}
	for _, member in ipairs(self._members) do
		table.insert(states, {
			id = member.profile.person.id,
			health = member.health / member.profile.health,
			focus = member.focus / member.profile.focus,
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
