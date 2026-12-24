local Campaign = require("game.campaign.campaign")
local Headquarters = require("game.campaign.headquarters")
local Save = require("core.save")
local config = require("game.config.headquarters")
local people = require("game.config.people")
local stakes = require("game.config.stakes")

---@param campaign Campaign
---@return Campaign
local function throughFile(campaign)
	local data = assert(Save.parse(Save.serialise(campaign:toData())))
	return assert(Campaign.restore(data))
end

--- Runs the agency's clock until the next job is done, past whatever pauses it on the way
---@param campaign Campaign
---@return Job finished
local function finishNextJob(campaign)
	local headquarters, agency = campaign:getHeadquarters(), campaign:getAgency()
	local count = #headquarters:getJobs()
	assert(count > 0)
	while #headquarters:getJobs() == count do
		agency:setSpeed(1)
		-- The extra minute is for a job left due now by another event pausing the clock first
		agency:update(headquarters:getTimeLeft(headquarters:getJobs()[1]) + 1)
	end
	local notice = assert(agency:getNotice())
	assert.are.equal("job_done", notice.kind)
	assert.are.equal(0, agency:getSpeed())
	return notice.job --[[@as Job]]
end

---@param campaign Campaign
local function finishTheJob(campaign)
	while #campaign:getHeadquarters():getJobs() > 0 do
		finishNextJob(campaign)
	end
end

---@param campaign Campaign
---@return string[] names Of the jobs under way, soonest first
local function jobNames(campaign)
	local names = {}
	for _, job in ipairs(campaign:getHeadquarters():getJobs()) do
		table.insert(names, Headquarters.jobName(job))
	end

	return names
end

---@param campaign Campaign
---@return integer
local function jobEvents(campaign)
	local count = 0
	for _, entry in ipairs(campaign:toData().agency.schedule.entries) do
		if entry.kind == "job_done" then
			count = count + 1
		end
	end

	return count
end

--- A campaign in the tower, with every upgrade started and the move, which only from there can all
--- be at once
---@return Campaign
local function withFiveJobs()
	local campaign = Campaign.new(7)
	local headquarters = campaign:getHeadquarters()
	local organisation = campaign:getPlayerOrganisation()
	organisation.money = 100000
	organisation.building = 4
	for id in pairs(config.levels) do
		organisation.upgrades[id] = 3
	end
	assert.is_true(headquarters:move())
	for _, id in ipairs({ "quarters", "infirmary", "training", "radio" }) do
		assert.is_true(headquarters:upgrade(id))
	end

	return campaign
end

---@param campaign Campaign
---@param id UpgradeId
local function build(campaign, id)
	assert.is_true(campaign:getHeadquarters():upgrade(id))
	finishTheJob(campaign)
end

---@type Call
local call = { id = 9999, difficulty = 1, kind = "mugging", seed = 1, x = 1, y = 1, arrivedAt = 0, expiresAt = 60 }

describe("Headquarters", function()
	it("starts at building 1 with no upgrades, as does a save from before there were any", function()
		local campaign = Campaign.new(7)
		local organisation = campaign:getPlayerOrganisation()
		organisation.building, organisation.upgrades = nil, nil

		local headquarters = throughFile(campaign):getHeadquarters()

		assert.are.equal(1, headquarters:getBuilding())
		for id in pairs(config.levels) do
			assert.are.equal(0, headquarters:getLevel(id))
		end
		assert.are.same({}, headquarters:getJobs())
	end)

	it("gives a save from before there were buildings one that holds its team", function()
		local campaign = Campaign.new(7)
		local roster = campaign:getRoster()
		while #roster:getTeam() < 7 do
			roster:addFreeHero()
		end
		local organisation = campaign:getPlayerOrganisation()
		organisation.building, organisation.upgrades = nil, nil

		local headquarters = throughFile(campaign):getHeadquarters()

		assert.are.equal(3, headquarters:getBuilding())
		assert.are.equal(3, headquarters:getLevel("quarters"))
		for _, id in ipairs({ "infirmary", "training", "radio" }) do
			assert.are.equal(2, headquarters:getLevel(id))
		end
	end)

	it("moves up for money and time, once there are upgrade levels enough", function()
		local campaign = Campaign.new(7)
		local headquarters = campaign:getHeadquarters()
		local organisation = campaign:getPlayerOrganisation()
		organisation.money = 100000
		build(campaign, "quarters")
		build(campaign, "radio")
		assert.is_false(headquarters:move())
		assert.are.equal("Not enough upgrade levels", headquarters:problemWithMove())
		build(campaign, "training")
		local money = organisation.money

		assert.is_true(headquarters:move())
		assert.are.equal(money - config.moves[2].cost, organisation.money)
		assert.are.equal(1, headquarters:getBuilding())
		assert.are.equal(config.moves[2].hours * 60, headquarters:getTimeLeft(headquarters:getJobs()[1]))
		assert.are.equal("Move to the office", Headquarters.jobName(headquarters:getJobs()[1]))

		finishTheJob(campaign)

		assert.are.equal(2, headquarters:getBuilding())
		assert.is_true(headquarters:upgrade("radio"))
	end)

	it("finishes a job at once, leaving nothing to happen at its old time", function()
		local campaign = Campaign.new(7)
		local headquarters = campaign:getHeadquarters()
		campaign:getPlayerOrganisation().money = 100000
		assert.is_true(headquarters:upgrade("quarters"))

		campaign:finishJobsNow()

		assert.are.equal(1, headquarters:getLevel("quarters"))
		assert.are.same({}, headquarters:getJobs())
		for _, entry in ipairs(campaign:toData().agency.schedule.entries) do
			assert.are_not.equal("job_done", entry.kind)
		end
	end)

	it("moves up at once, finishing a move under way rather than moving twice", function()
		local campaign = Campaign.new(7)
		local headquarters = campaign:getHeadquarters()
		local organisation = campaign:getPlayerOrganisation()
		campaign:moveUpNow()
		assert.are.equal(2, headquarters:getBuilding())

		organisation.money = 100000
		organisation.upgrades.radio, organisation.upgrades.quarters = 3, 3
		assert.is_true(headquarters:move())
		campaign:moveUpNow()

		assert.are.equal(3, headquarters:getBuilding())
		assert.are.same({}, headquarters:getJobs())
		for _ = 1, 5 do
			campaign:moveUpNow()
		end
		assert.are.equal(5, headquarters:getBuilding())
		assert.are.equal("In the biggest building", headquarters:problemWithMove())
	end)

	it("takes no blame for ignoring a call beyond the agency, but does for failing it", function()
		local campaign = Campaign.new(7)
		local agency, standings = campaign:getAgency(), campaign:getStandings()
		local beyond = assert(agency:openCall({ difficulty = 3, x = 1, y = 1 }))
		assert.is_true(beyond.beyond)
		local hope, chaos = standings:getHope(), standings:getChaos()

		agency:expireCall(beyond.id)

		assert.are.same({ hope, chaos }, { standings:getHope(), standings:getChaos() })
		for _, entry in ipairs(campaign:toData().agency.schedule.entries) do
			assert.are_not.equal("call_returns", entry.kind)
		end

		local failed = assert(agency:openCall({ difficulty = 3, x = 1, y = 1 }))
		campaign:moveUpNow()
		campaign:moveUpNow()
		campaign:finishMission(failed, false, {}, 0)

		assert.is_true(standings:getHope() < hope)
		assert.is_true(throughFile(campaign):getAgency():getCall(failed.id) == nil)
		assert.is_true(failed.beyond)
	end)

	it("takes the money at the start, and raises the level when the time has passed", function()
		local campaign = Campaign.new(7)
		local headquarters, agency = campaign:getHeadquarters(), campaign:getAgency()
		local money = campaign:getStandings():getMoney()
		local next = headquarters:getNext("quarters") --[[@as UpgradeLevel]]

		assert.is_true(headquarters:upgrade("quarters"))
		assert.are.equal(money - next.cost, campaign:getStandings():getMoney())
		assert.are.equal(0, headquarters:getLevel("quarters"))
		assert.are.equal(next.hours * 60, headquarters:getTimeLeft(headquarters:getJobs()[1]))

		local loaded = throughFile(campaign)
		agency = loaded:getAgency()
		while #loaded:getHeadquarters():getJobs() > 0 do
			agency:setSpeed(1)
			agency:update(100000)
		end

		assert.are.equal(1, loaded:getHeadquarters():getLevel("quarters"))
		assert.are.equal(next.hours * 60, agency:getTime())
		assert.are.equal(0, agency:getSpeed())
		assert.are.equal("job_done", (agency:getNotice() --[[@as AgencyNotice]]).kind)
	end)

	it("refuses without the money, with its job under way, or past the building's size", function()
		local campaign = Campaign.new(7)
		local headquarters = campaign:getHeadquarters()
		local organisation = campaign:getPlayerOrganisation()

		organisation.money = 0
		assert.is_false(headquarters:upgrade("radio"))
		assert.are.same({}, headquarters:getJobs())

		organisation.money = config.levels.radio[1].cost + config.levels.training[1].cost
		assert.is_true(headquarters:upgrade("radio"))
		assert.is_false(headquarters:upgrade("radio"))
		assert.are.equal("Under way", headquarters:problemWith("radio"))
		assert.is_true(headquarters:upgrade("training"))
		assert.is_false(headquarters:upgrade("infirmary"))
		assert.are.equal("Not enough money", headquarters:problemWith("infirmary"))
		assert.are.equal(0, organisation.money)

		finishTheJob(campaign)
		organisation.money = 100000
		assert.is_false(headquarters:upgrade("radio"))
		assert.are.equal(1, headquarters:getLevel("radio"))

		organisation.building = #config.levels.radio + 1
		organisation.upgrades.radio = #config.levels.radio
		assert.is_false(headquarters:upgrade("radio"))
		assert.are.equal("At the most level", headquarters:problemWith("radio"))
	end)

	it("runs the upgrades and the move at once, held to the building it is in", function()
		local campaign = withFiveJobs()
		local headquarters = campaign:getHeadquarters()

		assert.are.equal(5, #headquarters:getJobs())
		assert.are.equal(5, jobEvents(campaign))
		assert.is_false(headquarters:move())
		assert.are.equal("Under way", headquarters:problemWithMove())

		assert.are.equal("quarters", finishNextJob(campaign).upgrade)
		assert.are.equal("At the most for this building", headquarters:problemWith("quarters"))
	end)

	it("needs finished upgrade levels to move", function()
		local campaign = Campaign.new(7)
		local headquarters = campaign:getHeadquarters()
		campaign:getPlayerOrganisation().money = 100000
		for _, id in ipairs({ "quarters", "radio", "training" }) do
			assert.is_true(headquarters:upgrade(id))
		end

		assert.are.equal("Not enough upgrade levels", headquarters:problemWithMove())
		finishTheJob(campaign)
		assert.is_true(headquarters:move())
		assert.is_true(headquarters:upgrade("infirmary"))
	end)

	it("finishes each job at its own time, soonest first whatever order they started in", function()
		local campaign = Campaign.new(7)
		local headquarters, agency = campaign:getHeadquarters(), campaign:getAgency()
		local organisation = campaign:getPlayerOrganisation()
		organisation.money = 100000
		organisation.building = 2
		organisation.upgrades.quarters = 1
		assert.is_true(headquarters:upgrade("quarters"))
		assert.is_true(headquarters:upgrade("radio"))
		local radio, quarters = headquarters:getJobs()[1], headquarters:getJobs()[2]
		assert.are.same({ "radio", "quarters" }, { radio.upgrade, quarters.upgrade })

		assert.are.equal("radio", finishNextJob(campaign).upgrade)

		assert.are.equal(radio.doneAt, agency:getTime())
		assert.are.same({ quarters }, headquarters:getJobs())
		assert.are.equal(1, headquarters:getLevel("quarters"))
		assert.are.equal(1, jobEvents(campaign))
		assert.are.equal("quarters", finishNextJob(campaign).upgrade)
		assert.are.equal(quarters.doneAt, agency:getTime())
		assert.are.equal(2, headquarters:getLevel("quarters"))
	end)

	it("gives a notice for each of two jobs due at the same minute", function()
		local campaign = Campaign.new(7)
		local headquarters, agency = campaign:getHeadquarters(), campaign:getAgency()
		assert.is_true(headquarters:upgrade("radio"))
		assert.is_true(headquarters:upgrade("training"))
		local doneAt = headquarters:getJobs()[1].doneAt

		assert.are.equal("radio", finishNextJob(campaign).upgrade)
		assert.are.same({ "Training room level 1" }, jobNames(campaign))
		assert.are.equal("training", finishNextJob(campaign).upgrade)
		assert.are.equal(doneAt, agency:getTime())
	end)

	it("keeps every job through saving and loading", function()
		local campaign = withFiveJobs()
		local names = jobNames(campaign)

		local loaded = throughFile(campaign)

		assert.are.same(names, jobNames(loaded))
		finishTheJob(loaded)
		assert.are.equal(5, loaded:getHeadquarters():getBuilding())
		for id in pairs(config.levels) do
			assert.are.equal(4, loaded:getHeadquarters():getLevel(id))
		end
		assert.are.equal(0, jobEvents(loaded))
	end)

	it("carries over the one job of an older save, finished by its event", function()
		for _, finish in ipairs({ finishTheJob, Campaign.finishJobsNow }) do
			local campaign = Campaign.new(7)
			assert.is_true(campaign:getHeadquarters():upgrade("radio"))
			local data = campaign:toData()
			local organisation = data.organisations[data.playerId]
			organisation.job, organisation.jobs = organisation.jobs[1], nil
			for _, entry in ipairs(data.agency.schedule.entries) do
				if entry.kind == "job_done" then
					entry.data = {}
				end
			end

			local loaded = throughFile(campaign)

			assert.are.same({ "Dispatch radio level 1" }, jobNames(loaded))
			assert.is_nil(loaded:getPlayerOrganisation().job)
			assert.is_true(loaded:getHeadquarters():upgrade("training"))
			finish(loaded)
			assert.are.equal(1, loaded:getHeadquarters():getLevel("radio"))
			assert.are.equal(1, loaded:getHeadquarters():getLevel("training"))
			assert.are.equal(0, jobEvents(loaded))
		end
	end)

	it("moves up at once from a move under way, leaving the upgrades running", function()
		local campaign = withFiveJobs()

		campaign:moveUpNow()

		assert.are.equal(5, campaign:getHeadquarters():getBuilding())
		assert.are.equal(4, #campaign:getHeadquarters():getJobs())
		assert.are.equal(4, jobEvents(campaign))
	end)

	it("shortens injuries with the infirmary, from then on", function()
		local campaign = Campaign.new(7)
		local person = campaign:getPlayerPeople()[1]
		build(campaign, "infirmary")

		campaign:finishMission(call, true, { { id = person.id, health = 0 } }, 0)

		local percent = config.levels.infirmary[1].timePercent
		assert.are.equal(math.floor(stakes.injuryMinutes * percent / 100), campaign:getInjuryLeft(person))
	end)

	it("heals faster with the infirmary, without anyone's health jumping as it is finished", function()
		local campaign = Campaign.new(7)
		local person = campaign:getPlayerPeople()[1]
		local headquarters, agency = campaign:getHeadquarters(), campaign:getAgency()
		campaign:finishMission(call, true, { { id = person.id, health = 0 } }, 0)
		assert.is_true(headquarters:upgrade("infirmary"))
		local doneAt = headquarters:getJobs()[1].doneAt

		finishTheJob(campaign)

		local atTheOldRate = math.min(1, doneAt / people.healthRecoveryMinutes)
		assert.are.equal(atTheOldRate, campaign:getHealthShare(person))

		person.condition = { health = 0, at = agency:getTime() }
		agency:setSpeed(1)
		agency:update(60)
		local faster = people.healthRecoveryMinutes * config.levels.infirmary[1].timePercent / 100
		assert.is_near((agency:getTime() - person.condition.at) / faster, campaign:getHealthShare(person), 1e-9)
	end)

	it("gives more experience with the training room", function()
		local campaign = Campaign.new(7)
		local person = campaign:getPlayerPeople()[1]
		build(campaign, "training")

		local gains = campaign:finishMission(call, true, { { id = person.id, health = 1 } }, 200)

		assert.are.equal(200 * config.levels.training[1].experiencePercent / 100, gains[1].experience)
	end)

	it("keeps new calls open longer with the radio, and more of them, leaving the open ones", function()
		local campaign = Campaign.new(7)
		local agency = campaign:getAgency()
		local before = assert(agency:openCall())
		local expiresAt = before.expiresAt
		build(campaign, "radio")

		local after = assert(agency:openCall())

		assert.are.equal(expiresAt, before.expiresAt)
		local hours = require("game.config.agency").difficulties[after.difficulty].hours
		local lasts = math.floor(hours * 60 * config.levels.radio[1].lastsPercent / 100)
		assert.are.equal(lasts, after.expiresAt - after.arrivedAt)

		local calls = config.levels.radio[1].calls
		while #agency:getCalls() < calls do
			assert(agency:openCall())
		end
		assert.is_nil(agency:openCall())
	end)
end)
