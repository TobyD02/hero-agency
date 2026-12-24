local Campaign = require("game.campaign.campaign")
local CampaignWindow = require("game.debug.campaign_window")
local Save = require("core.save")
local stakes = require("game.config.stakes")

---@return CampaignWindow window
---@return Campaign campaign
---@return { count: integer } saves
local function open()
	local campaign = Campaign.new(7)
	local saves = { count = 0 }
	local window = CampaignWindow.new(function()
		return campaign
	end, function()
		saves.count = saves.count + 1
	end)
	return window, campaign, saves
end

---@param campaign Campaign
---@return Call
local function call(campaign)
	local agency = campaign:getAgency()
	agency:setSpeed(20)
	agency:update(60)
	return agency:getCalls()[1]
end

describe("CampaignWindow", function()
	it("adds money, saving it", function()
		local window, campaign, saves = open()

		window:addMoney(1000)

		assert.are.equal(stakes.startMoney + 1000, campaign:getStandings():getMoney())
		assert.are.equal(1, saves.count)
	end)

	it("keeps Hope and Chaos within their limits, and no Hope ends the campaign", function()
		local window, campaign = open()
		local standings = campaign:getStandings()

		window:changeChaos(stakes.mostChaos)
		window:changeHope(stakes.mostHope)
		assert.are.equal(stakes.mostChaos, standings:getChaos())
		assert.are.equal(stakes.mostHope, standings:getHope())

		window:changeChaos(-stakes.mostChaos - 10)
		window:changeHope(-stakes.mostHope - 10)
		assert.are.equal(0, standings:getChaos())
		assert.are.equal(0, standings:getHope())
		assert.is_true(standings:isHopeLost())
	end)

	it("recovers the injured", function()
		local window, campaign = open()
		local person = campaign:getPlayerPeople()[1]
		campaign:finishMission(call(campaign), true, { { id = person.id, health = 0 } }, 0)
		assert.are.equal(1, window:getInjuredCount())

		window:recoverEveryone()

		assert.are.equal(0, window:getInjuredCount())
		assert.are.equal(1, campaign:getHealthShare(person))
	end)

	it("adds a hero for nothing, who is saved on the team", function()
		local window, campaign = open()
		local team = #campaign:getPlayerPeople()

		window:addHero()

		local loaded = assert(Campaign.restore(assert(Save.parse(Save.serialise(campaign:toData())))))
		assert.are.equal(team + 1, #loaded:getPlayerPeople())
		assert.are.equal(stakes.startMoney, loaded:getStandings():getMoney())
	end)

	it("leaves a mission in play able to finish", function()
		local window, campaign = open()
		local mission = call(campaign)
		local person = campaign:getPlayerPeople()[1]

		window:addHero()
		window:recoverEveryone()
		window:changeHope(-stakes.mostHope)
		campaign:finishMission(mission, true, { { id = person.id, health = 0.5 } }, 100)

		assert.is_false(campaign:getStandings():isHopeLost())
		assert.are.equal(0.5, campaign:getHealthShare(person))
	end)

	it("draws what there is, and does what the pressed button says", function()
		local window, campaign = open()
		local text = {}
		---@type any A stand-in with only what the window uses of the GUI
		local gui = {
			Text = function(line)
				table.insert(text, line)
			end,
			Button = function(label)
				return label == "Money +100"
			end,
			SameLine = function() end,
		}

		window:draw(gui)

		assert.are.equal("Money: " .. stakes.startMoney, text[1])
		assert.are.equal(stakes.startMoney + 100, campaign:getStandings():getMoney())
	end)
end)
