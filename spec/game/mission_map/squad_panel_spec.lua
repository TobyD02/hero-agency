local testHeroes = require("spec.heroes")
local SquadPanel = require("game.mission_map.squad_panel")

describe("SquadPanel", function()
	it("gives a hero's name, health, stats, chance of avoiding hits and abilities", function()
		local member = testHeroes.squad(1):getMembers()[1]
		member.health = 41.2

		assert.are.same({
			"Test Hero",
			"Health: 42 / 100   Focus: 400 / 400",
			"STR 10   DEX 10   CON 10",
			"INT 10   WIS 10   CHA 10",
			"Avoid hits: 15%, guarding 30%",
			"Abilities: Punch, Field medicine",
		}, SquadPanel.describe(member))
	end)

	it("says when a hero is down", function()
		local member = testHeroes.squad(1):getMembers()[1]
		member.health = 0

		assert.are.equal("Health: Down   Focus: 400 / 400", SquadPanel.describe(member)[2])
	end)
end)
