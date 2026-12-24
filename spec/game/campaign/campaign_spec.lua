local Campaign = require("game.campaign.campaign")
local Save = require("core.save")
local Roles = require("game.people.roles")
local maps = require("game.content.maps")
local config = require("game.config.campaign")
local stakes = require("game.config.stakes")

--- Saves and loads through text, as the game does
---@param campaign Campaign
---@return Campaign
local function throughFile(campaign)
	local data = assert(Save.parse(Save.serialise(campaign:toData())))
	return assert(Campaign.restore(data))
end

describe("Campaign", function()
	it("starts with the player's organisation and its heroes, each with their own ID", function()
		local campaign = Campaign.new(7)

		local people = campaign:getPlayerPeople()
		assert.are.equal(config.startingHeroes, #people)
		local seen = { [campaign:getPlayerOrganisation().id] = true }
		for _, person in ipairs(people) do
			assert.is_nil(seen[person.id])
			seen[person.id] = true
			assert.are.equal(campaign:getPlayerOrganisation().id, person.organisationId)
		end
	end)

	it("starts with heroes in a role that can manage alone", function()
		for seed = 1, 200 do
			for _, person in ipairs(Campaign.new(seed * 1000003):getPlayerPeople()) do
				assert.is_true(config.startingRoles[Roles.suggest(person.stats, person.abilities).id])
			end
		end
	end)

	it("can make its first hire at once", function()
		local campaign = Campaign.new(7)
		local roster = campaign:getRoster()

		assert.is_true(roster:hire(roster:getCandidates()[1].id))
	end)

	it("keeps the team an older save has", function()
		local campaign = Campaign.new(7)
		campaign:getRoster():addFreeHero()
		campaign:getRoster():addFreeHero()

		assert.are.equal(config.startingHeroes + 2, #throughFile(campaign):getPlayerPeople())
	end)

	it("starts the same from the same seed, and differently from another", function()
		assert.are.same(Campaign.new(7):toData(), Campaign.new(7):toData())
		assert.are_not.same(Campaign.new(7):toData().people, Campaign.new(8):toData().people)
	end)

	it("has the same heroes after being saved and loaded", function()
		local campaign = Campaign.new(7)

		local loaded = throughFile(campaign)

		assert.are.same(campaign:getPlayerPeople(), loaded:getPlayerPeople())
		assert.are.same(campaign:getPlayerOrganisation(), loaded:getPlayerOrganisation())
	end)

	it("remembers who went last, and a save from before it did still loads", function()
		local campaign = Campaign.new(7)
		assert.are.same({}, throughFile(campaign):getLastSquad())

		local people = campaign:getPlayerPeople()
		campaign:setLastSquad(people)

		assert.are.equal(#people, #throughFile(campaign):getLastSquad())
		assert.are.equal(people[1].id, throughFile(campaign):getLastSquad()[1])
	end)

	it("lists only the player's people, in the order they joined", function()
		local data = Campaign.new(7):toData()
		local template = data.people[2]
		---@param id integer
		---@param organisationId integer
		---@return Person
		local function copy(id, organisationId)
			return {
				id = id,
				organisationId = organisationId,
				firstName = template.firstName,
				lastName = template.lastName,
				look = template.look,
				stats = template.stats,
				abilities = template.abilities,
				level = template.level,
				experience = template.experience,
				unspentPoints = template.unspentPoints,
				offers = template.offers,
			}
		end
		data.people[999] = copy(999, 5)
		data.people[500] = copy(500, data.playerId)
		local campaign = assert(Campaign.restore(data))

		local ids = {}
		for _, person in ipairs(campaign:getPlayerPeople()) do
			table.insert(ids, person.id)
		end

		local sorted = { table.unpack(ids) }
		table.sort(sorted)
		assert.are.same(sorted, ids)
		assert.are.equal(500, ids[#ids])
		assert.are.equal(config.startingHeroes + 1, #ids)
	end)

	it("takes IDs that were never used when one is added after loading", function()
		local data = Campaign.new(7):toData()

		assert.is_true(data.nextId > data.playerId)
		for id in pairs(data.people) do
			assert.is_true(data.nextId > id)
		end
	end)

	it("refuses saves it cannot play", function()
		local good = Campaign.new(7):toData()

		local wrongVersion = Campaign.new(7):toData()
		wrongVersion.version = 99
		local noPlayer = Campaign.new(7):toData()
		noPlayer.playerId = 1234
		local noPeople = Campaign.new(7):toData()
		noPeople.people = nil
		local noAgency = Campaign.new(7):toData()
		noAgency.agency = nil

		assert.is_nil(Campaign.restore(wrongVersion))
		assert.is_nil(Campaign.restore(noPlayer))
		assert.is_nil(Campaign.restore(noPeople))
		assert.is_nil(Campaign.restore(noAgency))
		assert.is_not_nil(Campaign.restore(good))
	end)

	it("keeps the clock and calls through saving and loading", function()
		local campaign = Campaign.new(7)
		local agency = campaign:getAgency()
		agency:setSpeed(20)
		agency:update(60) -- Until the first call arrives
		assert.are.equal(1, #agency:getCalls())

		local loaded = throughFile(campaign):getAgency()

		assert.are.equal(agency:getTime(), loaded:getTime())
		assert.are.same(agency:getCalls(), loaded:getCalls())
	end)

	it("gives calls IDs that no person or organisation has", function()
		local campaign = Campaign.new(7)
		local agency = campaign:getAgency()
		agency:setSpeed(20)
		agency:update(60)

		local callId = agency:getCalls()[1].id
		for _, person in ipairs(campaign:getPlayerPeople()) do
			assert.are_not.equal(callId, person.id)
		end
		assert.are_not.equal(callId, campaign:getPlayerOrganisation().id)
	end)

	it("keeps the downed at home after a mission, won or failed", function()
		local campaign = Campaign.new(7)
		campaign:getRoster():addFreeHero()
		local people = campaign:getPlayerPeople()
		---@type Call
		local call = { id = 99, difficulty = 1, kind = "mugging", seed = 1, x = 1, y = 1, arrivedAt = 0, expiresAt = 60 }

		campaign:finishMission(call, true, { { id = people[1].id, health = 0 } }, 0)
		campaign:finishMission(call, false, { { id = people[2].id, health = 0 } }, 0)

		assert.are.equal(stakes.injuryMinutes, campaign:getInjuryLeft(people[1]))
		assert.are.equal(stakes.failedInjuryMinutes, campaign:getInjuryLeft(people[2]))
		assert.are.equal(#people - 2, #campaign:getFitPeople())
		assert.are.equal(#people - 2, #throughFile(campaign):getFitPeople())
	end)

	it("keeps a call open until its mission has finished, through quitting", function()
		local campaign = Campaign.new(7)
		local agency = campaign:getAgency()
		agency:setSpeed(20)
		agency:update(60)
		local call = agency:getCalls()[1]

		local loaded = throughFile(campaign)
		assert.are.same(call, loaded:getAgency():getCall(call.id))

		loaded:finishMission(call, true, {}, 0)
		assert.is_nil(loaded:getAgency():getCall(call.id))
	end)

	it("remembers how a hero was set up through saving and loading", function()
		local campaign = Campaign.new(7)
		local setup = { priorities = { heal = 1, save = 4 }, attack = "punch", block = "guard", support = "first_aid" }
		campaign:getPlayerPeople()[1].setup = setup

		assert.are.same(setup, throughFile(campaign):getPlayerPeople()[1].setup)
	end)

	it("keeps what heroes have left after a mission, through saving and loading", function()
		local campaign = Campaign.new(7)
		local person = campaign:getPlayerPeople()[1]
		---@type Call
		local call = { id = 99, difficulty = 1, kind = "mugging", seed = 1, x = 1, y = 1, arrivedAt = 0, expiresAt = 60 }

		campaign:finishMission(call, true, { { id = person.id, health = 0.5 } }, 0)

		local loaded = throughFile(campaign)
		assert.are.equal(0.5, loaded:getHealthShare(loaded:getPlayerPeople()[1]))
	end)

	it("shares a mission's experience among those who went as experience", function()
		local campaign = Campaign.new(7)
		campaign:getRoster():addFreeHero()
		local people = campaign:getPlayerPeople()
		---@type Call
		local call = { id = 99, difficulty = 1, kind = "mugging", seed = 1, x = 1, y = 1, arrivedAt = 0, expiresAt = 60 }
		local heroes = {
			{ id = people[1].id, health = 1 },
			{ id = people[2].id, health = 0 },
		}

		local gains = campaign:finishMission(call, false, heroes, 601)

		assert.are.same({ person = people[1], experience = 300, levels = 1 }, gains[1])
		local loaded = throughFile(campaign):getPlayerPeople()[2]
		assert.are.equal(2, loaded.level)
		assert.are.equal(50, loaded.experience)
	end)

	it("has a hero fit again once the injury has passed", function()
		local data = Campaign.new(7):toData()
		data.people[2].injuredUntil = 100
		data.agency.time = 100
		local campaign = assert(Campaign.restore(data))

		assert.are.equal(#campaign:getPlayerPeople(), #campaign:getFitPeople())
	end)

	--- A campaign with a call open and another due to come back
	---@return Campaign campaign
	---@return Call open
	---@return table returning Its data in the schedule
	local function withCalls()
		local campaign = Campaign.new(7)
		local agency = campaign:getAgency()
		local open = assert(agency:openCall())
		local returning = { difficulty = 1, x = 400, y = 200 }
		local schedule = campaign:toData().agency.schedule
		table.insert(schedule.entries, { at = 100000, kind = "call_returns", data = returning, seq = schedule.nextSeq })
		schedule.nextSeq = schedule.nextSeq + 1
		open.x, open.y = 80, 40
		return campaign, open, returning
	end

	it("watches a bigger map after a move, with its calls in the same place in the world", function()
		local campaign, open, returning = withCalls()

		campaign:moveUpNow()

		local within = assert(maps[2].previous)
		assert.are.equal(maps[2], campaign:getArea())
		assert.is_near(within.x + within.width / 10, open.x, 0.001)
		assert.is_near(within.y + within.height / 10, open.y, 0.001)
		assert.is_near(within.x + within.width / 2, returning.x, 0.001)
		assert.is_near(within.y + within.height / 2, returning.y, 0.001)
	end)

	it("moves the calls when the job of a move is done", function()
		local campaign, open = withCalls()
		local organisation = campaign:getPlayerOrganisation()
		organisation.jobs = { { kind = "move", level = 2, doneAt = 100 } }

		campaign:finishJobsNow()

		assert.are.equal(maps[2], campaign:getArea())
		assert.is_near(assert(maps[2].previous).x + assert(maps[2].previous).width / 10, open.x, 0.001)
	end)

	it("moves the calls of an older save onto its building's map, and only once", function()
		local campaign, open = withCalls()
		campaign:getPlayerOrganisation().building = 2
		campaign:toData().agency.mapSize = nil
		-- On the old map, which was 600 tall
		open.x, open.y = 400, 300

		local loaded = throughFile(campaign)
		local moved = assert(loaded:getAgency():getCall(open.id))
		local again = assert(throughFile(loaded):getAgency():getCall(open.id))

		local within = assert(maps[2].previous)
		assert.is_near(within.x + within.width / 2, moved.x, 0.001)
		assert.is_near(within.y + within.height / 2, moved.y, 0.001)
		assert.are.same(moved, again)
	end)
end)
