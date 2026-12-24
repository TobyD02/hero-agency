local SquadSuggestion = require("game.team.squad_suggestion")
local testHeroes = require("spec.heroes")

---@type table<string, AbilityId[]>
local ABILITIES = {
	dps = { "basic_strike", "first_aid", "punch", "jab" },
	tank = { "basic_strike", "first_aid", "iron_guard", "goad" },
	healer = { "basic_strike", "first_aid", "field_medicine", "inspire" },
}

---@param id integer
---@param role "dps"|"tank"|"healer"
---@param level integer?
---@return Person
local function person(id, role, level)
	local made = testHeroes.profile(nil, ABILITIES[role]).person
	made.id, made.level = id, level or 1
	return made
end

---@return number
local function well()
	return 1
end

describe("SquadSuggestion", function()
	it("keeps those who went last time, however they compare", function()
		local fit = { person(1, "tank", 9), person(2, "dps"), person(3, "dps"), person(4, "healer", 9) }

		assert.are.same({ 2, 3 }, SquadSuggestion.suggest(fit, 2, { 3, 2 }, well))
	end)

	it("fills the place of one who is not fit with a role that is missing", function()
		-- Number 9 went last time, and is injured or gone
		local fit = { person(1, "tank"), person(2, "dps", 2), person(3, "dps"), person(4, "healer") }

		assert.are.same({ 1, 3, 4 }, SquadSuggestion.suggest(fit, 3, { 1, 3, 9 }, well))
	end)

	it("takes the higher level of two of a role, unless they are badly hurt", function()
		local fit = { person(1, "dps"), person(2, "dps", 3) }

		assert.are.same({ 2 }, SquadSuggestion.suggest(fit, 1, {}, well))
		assert.are.same({ 1 }, SquadSuggestion.suggest(fit, 1, {}, function(who)
			return who.id == 2 and 0.2 or 1
		end))
	end)

	it("puts far more experience before balance", function()
		local fit = { person(1, "dps"), person(2, "dps", 8), person(3, "healer") }

		assert.are.same({ 1, 2 }, SquadSuggestion.suggest(fit, 2, { 1 }, well))
	end)

	it("sends everyone there is when they are few", function()
		assert.are.same({ 1, 2 }, SquadSuggestion.suggest({ person(1, "dps"), person(2, "dps") }, 4, {}, well))
	end)
end)
