local Campaign = require("game.campaign.campaign")
local Save = require("core.save")
local config = require("game.config.team")

---@param campaign Campaign
---@return Campaign
local function throughFile(campaign)
	local data = assert(Save.parse(Save.serialise(campaign:toData())))
	return assert(Campaign.restore(data))
end

describe("Roster", function()
	it("starts with people for hire, no two with one name", function()
		local campaign = Campaign.new(7)
		local roster = campaign:getRoster()

		assert.are.equal(config.startingCandidates, #roster:getCandidates())
		local names = {}
		for _, people in ipairs({ roster:getTeam(), roster:getCandidates() }) do
			for _, person in ipairs(people) do
				local name = person.firstName .. " " .. person.lastName
				assert.is_nil(names[name])
				names[name] = true
			end
		end
	end)

	it("hires someone for the cost, which lasts through saving", function()
		local campaign = Campaign.new(7)
		local roster = campaign:getRoster()
		local team = #roster:getTeam()
		local money = campaign:getStandings():getMoney()
		campaign:getPlayerOrganisation().upgrades.quarters = 1

		assert.is_true(roster:hire(roster:getCandidates()[1].id))

		assert.are.equal(money - config.hiringCost, campaign:getStandings():getMoney())
		assert.are.equal(team + 1, #throughFile(campaign):getRoster():getTeam())
	end)

	it("refuses to hire without the money, or someone already on the team", function()
		local campaign = Campaign.new(7)
		local roster = campaign:getRoster()
		assert.is_false(roster:hire(roster:getTeam()[1].id))

		campaign:getPlayerOrganisation().money = config.hiringCost - 1

		assert.is_false(roster:hire(roster:getCandidates()[1].id))
		assert.are.equal(config.hiringCost - 1, campaign:getStandings():getMoney())
	end)

	it("hires no more than the quarters hold, though a free hero joins anyway", function()
		local campaign = Campaign.new(7)
		local roster = campaign:getRoster()
		roster:addFreeHero()
		assert.is_false(roster:hasRoom())
		assert.is_false(roster:hire(roster:getCandidates()[1].id))
		assert.are.equal(#roster:getTeam(), roster:getMostHeroes())

		roster:addFreeHero()

		assert.is_true(#roster:getTeam() > roster:getMostHeroes())
		assert.is_true(roster:dismiss(roster:getTeam()[1].id))
		assert.is_false(roster:hire(roster:getCandidates()[1].id)) -- Still full
		assert.is_true(roster:dismiss(roster:getTeam()[1].id))
		assert.is_true(roster:hire(roster:getCandidates()[1].id))
	end)

	it("puts someone dismissed back up for hire, but never the last of the team", function()
		local roster = Campaign.new(7):getRoster()
		roster:addFreeHero()

		for _, person in ipairs(roster:getTeam()) do
			roster:dismiss(person.id)
		end

		assert.are.equal(1, #roster:getTeam())
		assert.is_false(roster:canDismiss(roster:getTeam()[1].id))
		assert.is_true(#roster:getCandidates() > config.startingCandidates)
	end)

	it("pays the team each day, and takes no more than there is", function()
		local campaign = Campaign.new(7)
		local roster = campaign:getRoster()
		local bill = #roster:getTeam() * config.dailyWage
		local money = campaign:getStandings():getMoney()
		local agency = campaign:getAgency()

		while agency:getTime() < 24 * 60 do
			agency:setSpeed(20) -- A call coming in pauses it
			agency:update(math.min(1, (24 * 60 - agency:getTime()) / 20))
		end
		assert.are.equal(money - bill, campaign:getStandings():getMoney())

		campaign:getPlayerOrganisation().money = bill - 1
		assert.are.equal(bill - 1, roster:payWages())
		assert.are.equal(0, campaign:getStandings():getMoney())
	end)

	it("adds newcomers as the agency's time passes, up to a limit", function()
		local campaign = Campaign.new(7)
		local roster = campaign:getRoster()
		local agency = campaign:getAgency()

		for _ = 1, 100 do
			agency:setSpeed(20) -- A call coming in pauses it
			agency:update(600)
		end
		assert.is_true(#roster:getCandidates() > config.startingCandidates)

		for _ = 1, config.mostCandidates do
			roster:addNewcomer()
		end
		assert.are.equal(config.mostCandidates, #roster:getCandidates())
	end)
end)
