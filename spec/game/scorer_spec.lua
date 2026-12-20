local Scorer = require("game.scorer")

describe("Scorer", function()
	it("rates a rescue by the share saved, rounded down", function()
		local expected = { [0] = "Disaster", "Poor", "Fair", "Great", "Perfect" }

		for saved = 0, 4 do
			assert.are.equal(expected[saved], Scorer.rate(saved, 4).label)
		end
		assert.are.equal("Fair", Scorer.rate(2, 3).label)
	end)

	it("adds up points and counts over several incidents", function()
		local scorer = Scorer.new()

		scorer:record({ { type = "villain_defeated" }, { type = "civilian_saved" } })
		scorer:record({ { type = "civilian_saved" }, { type = "rescue_finished", saved = 3, total = 4 } })

		assert.are.equal(750, scorer:getPoints())
		assert.are.equal(2, scorer:getCiviliansSaved())
		assert.are.equal(1, scorer:getVillainsDefeated())
	end)
end)
