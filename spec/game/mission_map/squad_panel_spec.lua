local testHeroes = require("spec.heroes")
local SquadPanel = require("game.mission_map.squad_panel")

describe("SquadPanel", function()
	it("gives a hero's name, health and stats", function()
		local member = testHeroes.squad(1):getMembers()[1]
		member.health = 41.2

		assert.are.same(
			{ "Test Hero", "Health: 42 / 100", "STR 10   DEX 10   CON 10", "INT 10   WIS 10   CHA 10" },
			SquadPanel.describe(member)
		)
	end)

	it("says when a hero is down", function()
		local member = testHeroes.squad(1):getMembers()[1]
		member.health = 0

		assert.are.equal("Health: Down", SquadPanel.describe(member)[2])
	end)
end)
