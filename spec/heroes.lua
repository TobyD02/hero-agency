--- Heroes for tests, the same every time
local Profile = require("game.people.profile")
local Squad = require("game.squad")
local statList = require("game.people.stats")

local heroes = {}

--- Sets of priorities for a test to start from, so that it does not depend on the usual ones
---@type table<"fight"|"support"|"objective", ActionPriorities>
heroes.priorities = {
	fight = { attack = 3 },
	support = { revive = 1, heal = 2 },
	objective = { save = 2, attack = 3 },
}

--- Sets each unit to one of those
---@param units Unit[]
---@param kind "fight"|"support"|"objective"
function heroes.set(units, kind)
	for _, unit in ipairs(units) do
		unit:getTactics():setAll(heroes.priorities[kind])
	end
end

--- A hero with every stat at 10, the basic abilities, Punch and Field medicine, unless given
--- otherwise
---@param stats table<StatName, integer>?
---@param abilities AbilityId[]?
---@return Profile
function heroes.profile(stats, abilities)
	local all = {}
	for _, stat in ipairs(statList) do
		all[stat.name] = stats and stats[stat.name] or 10
	end

	abilities = abilities or { "basic_strike", "punch", "guard", "first_aid", "field_medicine" }

	return Profile.derive({
		id = 1,
		firstName = "Test",
		lastName = "Hero",
		look = 6,
		stats = all,
		abilities = abilities,
		level = 1,
		experience = 0,
		unspentPoints = 0,
		offers = {},
	})
end

--- In place of math.random: nobody avoids a hit, and everything else stays random
---@param ... integer
---@return number
function heroes.noLuck(...)
	if ... then
		return math.random(...)
	end
	return 1
end

---@param size integer
---@return Squad
function heroes.squad(size)
	local profiles = {}
	for index = 1, size do
		profiles[index] = heroes.profile()
	end

	return Squad.new(profiles)
end

return heroes
