local class = require("core.class")
local Log = require("core.log")
local config = require("game.config.mission")

---@class SquadMember
---@field profile Profile
---@field health number None left means down

--- The heroes on a mission and the health they carry between incidents
---@class Squad
---@field _members SquadMember[]
local Squad = class()

---@param profiles Profile[]
---@return Squad
function Squad.new(profiles)
	local members = {}
	for index, profile in ipairs(profiles) do
		members[index] = { profile = profile, health = profile.health }
	end

	local self = setmetatable({ _members = members }, Squad)
	return self --[[@as Squad]]
end

---@param self Squad
---@return SquadMember[]
function Squad:getMembers()
	return self._members
end

--- Gives every member back part of their health, reviving those that are down
---@param self Squad
function Squad:resupply()
	for _, member in ipairs(self._members) do
		local most = member.profile.health
		member.health = math.min(most, member.health + most * config.supplyHealShare)
	end
	Log.info("Squad resupplied")
end

--- IDs of the people who are down
---@param self Squad
---@return integer[]
function Squad:getDowned()
	local ids = {}
	for _, member in ipairs(self._members) do
		if member.health <= 0 then
			table.insert(ids, member.profile.person.id)
		end
	end

	return ids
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
