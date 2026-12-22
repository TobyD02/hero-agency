local Campaign = require("game.campaign.campaign")
local config = require("game.config.stakes")

---@return Standings
local function newStandings()
	return Campaign.new(7):getStandings()
end

describe("Standings", function()
	it("pays for a won mission, which raises Hope and lowers Chaos", function()
		local standings = newStandings()

		standings:missionWon(3)

		assert.are.equal(config.startMoney + 900, standings:getMoney())
		assert.are.equal(config.startHope + 6, standings:getHope())
		assert.are.equal(config.startChaos - 6, standings:getChaos())
	end)

	it("costs Hope and raises Chaos for a failed or ignored call, more for a failed one", function()
		local failed, ignored = newStandings(), newStandings()

		failed:missionFailed(2)
		ignored:callIgnored(2)

		assert.are.equal(config.startHope - 8, failed:getHope())
		assert.are.equal(config.startChaos + 8, failed:getChaos())
		assert.are.equal(config.startHope - 4, ignored:getHope())
		assert.are.equal(config.startChaos + 4, ignored:getChaos())
		assert.are.equal(config.startMoney, failed:getMoney())
	end)

	it("keeps Hope and Chaos within their limits", function()
		local standings = newStandings()

		for _ = 1, 20 do
			standings:missionFailed(5)
		end
		assert.are.equal(0, standings:getHope())
		assert.are.equal(config.mostChaos, standings:getChaos())

		for _ = 1, 20 do
			standings:missionWon(5)
		end
		assert.are.equal(config.mostHope, standings:getHope())
		assert.are.equal(0, standings:getChaos())
	end)
end)
