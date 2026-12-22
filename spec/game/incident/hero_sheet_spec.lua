local HeroSheet = require("game.incident.hero_sheet")
local Incident = require("game.incident.incident")
local Layout = require("game.incident.layout")
local testHeroes = require("spec.heroes")

describe("HeroSheet", function()
	local squad = testHeroes.squad(1)
	local hero = Incident.new(Layout.new({ "@" }), squad, "combat"):getHeroes()[1]
	local member = squad:getMembers()[1]

	it("names a hero with their role", function()
		assert.are.equal("Test Hero, Damage", HeroSheet.title(member))
	end)

	it("lists health, stats and each ability", function()
		local sheet = HeroSheet.describe(hero, member)

		for _, part in ipairs({ "Level 1", "Health 100 / 100", "STR 10", "CHA 10", "Punch: ", "Field medicine: " }) do
			assert.are.equal(true, sheet:find(part, 1, true) ~= nil, part)
		end
	end)
end)
