local config = require("game.config.team")
local Roles = require("game.people.roles")

--- Whom to suggest sending on a mission
local SquadSuggestion = {}

--- Those who went last time and are fit, and then the best suited for the places left: someone of a
--- role the squad has none of first, and those of a higher level, less for being hurt
---@param fit Person[]
---@param most integer
---@param last integer[] The IDs of those who went last time
---@param healthOf fun(person: Person): number The share of their health each has, from 0 to 1
---@return integer[] ids
function SquadSuggestion.suggest(fit, most, last, healthOf)
	local went = {}
	for _, id in ipairs(last) do
		went[id] = true
	end

	local ids, left, roles = {}, {}, {}

	---@param person Person
	local function take(person)
		table.insert(ids, person.id)
		roles[Roles.suggest(person.stats, person.abilities).id] = true
	end

	for _, person in ipairs(fit) do
		if went[person.id] and #ids < most then
			take(person)
		else
			table.insert(left, person)
		end
	end

	while #ids < most and #left > 0 do
		local best, bestScore = nil, -math.huge
		for index, person in ipairs(left) do
			local score = person.level - (1 - healthOf(person)) * config.hurtWorth
			if not roles[Roles.suggest(person.stats, person.abilities).id] then
				score = score + config.newRoleWorth
			end
			if score > bestScore then
				best, bestScore = index, score
			end
		end
		take(table.remove(left, best))
	end

	return ids
end

return SquadSuggestion
