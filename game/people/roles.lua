local abilities = require("game.content.abilities")
local config = require("game.config.people")
local content = require("game.content.roles")

--- Which role someone's stats and abilities suggest
local Roles = {}

---@param id RoleId
---@return Role
function Roles.get(id)
	for _, role in ipairs(content) do
		if role.id == id then
			return role
		end
	end

	error("unknown role " .. tostring(id))
end

--- How many of each kind of ability they have beyond the basic ones, which everyone has
---@param ids AbilityId[]
---@return table<AbilityKind, integer>
local function extraKinds(ids)
	local basic = {}
	for _, id in ipairs(config.basicAbilities) do
		basic[id] = true
	end

	local counts = {}
	for _, id in ipairs(ids) do
		if not basic[id] then
			local kind = abilities[id].kind
			counts[kind] = (counts[kind] or 0) + 1
		end
	end

	return counts
end

--- What someone in a role starts doing, and with which buff. One that can buff does, in place of
--- taunting.
---@param role Role
---@param known { id: AbilityId, kind: AbilityKind }[] Their abilities
---@return ActionPriorities priorities
---@return AbilityId? buff The one to start with in use
function Roles.start(role, known)
	local priorities = {}
	for action, priority in pairs(role.priorities) do
		priorities[action] = priority
	end
	for _, ability in ipairs(known) do
		if role.buffs and ability.kind == "buff" then
			priorities.support = role.buffs
			return priorities, ability.id
		end
	end

	return priorities
end

---@param role Role
---@param stats Stats
---@param counts table<AbilityKind, integer>
---@return number
local function score(role, stats, counts)
	local total = 0
	for _, name in ipairs(role.stats) do
		total = total + stats[name]
	end
	local found = total / #role.stats

	for _, kind in ipairs(role.kinds) do
		found = found + (counts[kind] or 0) * config.roleAbilityWorth
	end

	return found
end

---@param stats Stats
---@param ids AbilityId[]
---@return Role
function Roles.suggest(stats, ids)
	local counts = extraKinds(ids)
	local best, bestScore

	for _, role in ipairs(content) do
		if not role.needs or counts[role.needs] then
			local found = score(role, stats, counts)
			if not best or found > bestScore then
				best, bestScore = role, found
			end
		end
	end

	return assert(best, "no role to suggest")
end

return Roles
