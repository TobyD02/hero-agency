local abilities = require("game.content.abilities")
local Growth = require("game.people.growth")
local Roles = require("game.people.roles")
local statList = require("game.people.stats")

--- What someone's role suggests they work on as they level up. It is only a hint, and follows the
--- role as their stats and abilities change.
local Advice = {}

---@param person Person
---@return Role
local function roleOf(person)
	return Roles.suggest(person.stats, person.abilities)
end

--- Whether an ability is of a kind their role wants
---@param person Person
---@param id AbilityId
---@return boolean
function Advice.suits(person, id)
	for _, kind in ipairs(roleOf(person).kinds) do
		if abilities[id].kind == kind then
			return true
		end
	end

	return false
end

--- The stats worth raising: their role's, and those that scale the abilities they have for it
---@param person Person
---@return table<StatName, boolean>
function Advice.stats(person)
	local wanted = {}
	for _, name in ipairs(roleOf(person).stats) do
		wanted[name] = true
	end
	for _, id in ipairs(Growth.extraAbilities(person)) do
		local stat = abilities[id].stat
		if stat and Advice.suits(person, id) then
			wanted[stat] = true
		end
	end

	return wanted
end

--- The hint in words
---@param person Person
---@return string
function Advice.describe(person)
	local role = roleOf(person)
	local wanted = Advice.stats(person)
	local names = {}
	for _, stat in ipairs(statList) do
		if wanted[stat.name] then
			table.insert(names, (stat.name:gsub("^%l", string.upper)))
		end
	end

	return string.format(
		"%s: raise %s, and look for %s abilities.",
		role.label,
		table.concat(names, " and "),
		table.concat(role.kinds, " or ")
	)
end

return Advice
