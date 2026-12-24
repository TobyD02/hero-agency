local class = require("core.class")
local Log = require("core.log")
local Random = require("core.random")
local config = require("game.config.campaign")
local stakes = require("game.config.stakes")
local headquartersConfig = require("game.config.headquarters")
local teamConfig = require("game.config.team")
local Roster = require("game.campaign.roster")
local Headquarters = require("game.campaign.headquarters")
local Standings = require("game.campaign.standings")
local SaveCheck = require("game.campaign.save_check")
local Condition = require("game.people.condition")
local Growth = require("game.people.growth")
local Roles = require("game.people.roles")
local Agency = require("game.agency.agency")
local agencyConfig = require("game.config.agency")
local maps = require("game.content.maps")

---@class Organisation
---@field id integer
---@field name string
---@field money integer
---@field building integer? The player's: its size, which is the most level of an upgrade
---@field upgrades table<UpgradeId, integer>? The player's: the level of each
---@field jobs Job[]? The player's: the work under way, in the order started
---@field job Job? Older saves only, from when there was one at a time

--- What is saved: plain data with no functions or object references, which refer to each other by ID
---@class CampaignData
---@field version integer
---@field nextId integer The next ID to give, to people and organisations alike
---@field randomState integer
---@field playerId integer The player's organisation
---@field hope integer The world's, as is Chaos
---@field chaos integer
---@field organisations table<integer, Organisation>
---@field people table<integer, Person>
---@field agency AgencyData The clock, the schedule and the open calls
---@field lastSquad integer[]? The IDs of those who went on the last mission, once there has been one

--- The agency's world, which outlasts any one mission and is what is saved
---@class Campaign
---@field _data CampaignData
---@field _random Random
---@field _agency Agency
---@field _standings Standings
---@field _roster Roster
---@field _headquarters Headquarters
local Campaign = class()

---@param data CampaignData
---@param random Random
---@return Campaign
local function make(data, random)
	local self = setmetatable({ _data = data, _random = random }, Campaign) --[[@as Campaign]]
	self._standings = Standings.new(data)
	self._roster = Roster.new(data, random, function()
		return self:takeId()
	end, function()
		return self._headquarters:getEffects("quarters").heroes
	end)
	self._agency = Agency.new(data.agency, agencyConfig, {
		takeId = function()
			return self:takeId()
		end,
		callIgnored = function(call)
			if not call.beyond then
				self._standings:callIgnored(call.difficulty)
			end
		end,
		chaos = function()
			return self._standings:getChaos() / stakes.mostChaos
		end,
		payWages = function()
			return self._roster:payWages()
		end,
		addNewcomer = function()
			return self._roster:addNewcomer()
		end,
		mostCalls = function()
			return self._headquarters:getEffects("radio").calls
		end,
		callLastsPercent = function()
			return self._headquarters:getEffects("radio").lastsPercent
		end,
		finishJob = function(which)
			return self:_finishJob(which)
		end,
		size = function()
			-- The first call is timed as a new campaign is made, before it has its headquarters
			return self._headquarters and self._headquarters:getBuilding() or headquartersConfig.startBuilding
		end,
		area = function()
			return self:getArea()
		end,
	})
	return self
end

--- The campaign's headquarters, which can be made once the player's organisation is in its data
---@param self Campaign
---@return Headquarters
function Campaign:_makeHeadquarters()
	local organisation = self:getPlayerOrganisation()
	Headquarters.fillIn(organisation, #self:getPlayerPeople())
	return Headquarters.new(organisation, {
		now = function()
			return self._agency:getTime()
		end,
		finishAt = function(job)
			self._agency:scheduleJobDone(job)
		end,
	})
end

--- Finishes one of the headquarters' jobs. Health is noted first, so that what has come back so far came
--- back at the rate there was, and a faster one makes nobody's jump.
---@param self Campaign
---@param which JobKey
---@return Job?
function Campaign:_finishJob(which)
	local now = self._agency:getTime()
	for _, person in pairs(self._data.people) do
		if person.condition then
			Condition.record(person, self:getHealthShare(person), now)
		end
	end

	local job = self._headquarters:finishJob(which)
	self:_fitCallsToMap()
	return job
end

--- Has the calls on the map of the building there is now, after a move or from an older save
---@param self Campaign
function Campaign:_fitCallsToMap()
	self._agency:fitToMap(maps, self._headquarters:getBuilding())
end

--- Finishes the headquarters' jobs without waiting for them, for testing
---@param self Campaign
function Campaign:finishJobsNow()
	for _, job in ipairs(self._headquarters:getJobs()) do
		self._agency:finishJobNow(job)
	end
end

--- Moves up a building without waiting, for testing: a move under way is finished, and with none the
--- next building is had at once. Upgrades under way carry on.
---@param self Campaign
function Campaign:moveUpNow()
	local move = self._headquarters:findJob("move")
	if move then
		self._agency:finishJobNow(move)
	else
		self._headquarters:moveUpNow()
		self:_fitCallsToMap()
	end
end

--- The next ID, for anything that is saved
---@param self Campaign
---@return integer
function Campaign:takeId()
	local id = self._data.nextId
	self._data.nextId = id + 1
	return id
end

--- Those a new campaign starts with: the first of those generated who are in a role it can start
--- with, or failing that the first of any
---@param people Person[] At least as many as are picked
---@return Person[]
local function firstHeroes(people)
	local picked = {}
	for _, person in ipairs(people) do
		if #picked < config.startingHeroes and config.startingRoles[Roles.suggest(person.stats, person.abilities).id] then
			table.insert(picked, person)
		end
	end
	for index = 1, config.startingHeroes do
		picked[index] = picked[index] or people[index]
	end

	return picked
end

--- A new campaign: the player's organisation, its first heroes and the people for hire
---@param seed integer
---@return Campaign
function Campaign.new(seed)
	local random = Random.new(seed)
	local self = make({
		version = config.saveVersion,
		nextId = 1,
		randomState = random:getState(),
		playerId = 0, -- Set below, once the organisation has its ID
		hope = stakes.startHope,
		chaos = stakes.startChaos,
		organisations = {},
		people = {},
		agency = Agency.newData(random:integer(1, Random.largestSeed)),
	}, random)

	local organisation = { id = self:takeId(), name = config.organisationName, money = stakes.startMoney }
	self._data.organisations[organisation.id] = organisation
	self._data.playerId = organisation.id
	self._headquarters = self:_makeHeadquarters()

	local people = self._roster:addPeople(config.startingHeroes + teamConfig.startingCandidates)
	for _, person in ipairs(firstHeroes(people)) do
		person.organisationId = organisation.id
	end

	return self
end

--- The campaign a save holds, or nil with the reason if it is not one this game can play
---@param data table
---@return Campaign? campaign
---@return string? problem
function Campaign.restore(data)
	local problem = SaveCheck.problemWith(data)
	if problem then
		return nil, problem
	end

	for _, person in pairs(data.people) do
		Growth.learnBasics(person)
	end

	local self = make(data --[[@as CampaignData]], Random.new(data.randomState))
	self._headquarters = self:_makeHeadquarters()
	local first = self._headquarters:getJobs()[1]
	if first then
		self._agency:nameJobDone(first)
	end
	self:_fitCallsToMap()
	return self
end

--- Minutes until a person is fit again, which is 0 if they are
---@param self Campaign
---@param person Person
---@return number
function Campaign:getInjuryLeft(person)
	return math.max(0, (person.injuredUntil or 0) - self._agency:getTime())
end

--- The share of their health a person has now
---@param self Campaign
---@param person Person
---@return number health From 0 to 1
function Campaign:getHealthShare(person)
	local percent = self._headquarters:getEffects("infirmary").timePercent
	return Condition.healthOf(person, self._agency:getTime(), percent)
end

--- The player's people who can go on a mission, in the order they were first known
---@param self Campaign
---@return Person[]
function Campaign:getFitPeople()
	local fit = {}
	for _, person in ipairs(self:getPlayerPeople()) do
		if self:getInjuryLeft(person) == 0 then
			table.insert(fit, person)
		end
	end

	return fit
end

--- Notes who is going on a mission, to suggest them for the next
---@param self Campaign
---@param people Person[]
function Campaign:setLastSquad(people)
	local ids = {}
	for index, person in ipairs(people) do
		ids[index] = person.id
	end
	self._data.lastSquad = ids
end

--- The IDs of those who went on the last mission, some of whom may have left the team since
---@param self Campaign
---@return integer[]
function Campaign:getLastSquad()
	return self._data.lastSquad or {}
end

--- What a hero who went on a mission got from it
---@class MissionGain
---@field person Person
---@field experience integer
---@field levels integer How many they went up

--- Applies how the mission of a call went: pay, Hope and Chaos, whether it comes back, what the
--- heroes have left, what they gained and who is injured
---@param self Campaign
---@param call Call
---@param completed boolean Whether it was won
---@param heroes HeroState[] Those who went, as they ended it
---@param shared integer The experience the mission gave, which they share
---@return MissionGain[] gains In the order of the heroes
function Campaign:finishMission(call, completed, heroes, shared)
	self._agency:closeCall(call.id)
	if completed then
		self._standings:missionWon(call.difficulty)
	else
		self._standings:missionFailed(call.difficulty)
		self._agency:followUp(call)
	end

	local lasts = completed and stakes.injuryMinutes or stakes.failedInjuryMinutes
	lasts = math.floor(lasts * self._headquarters:getEffects("infirmary").timePercent / 100)
	local trained = math.floor(shared * self._headquarters:getEffects("training").experiencePercent / 100)
	local now = self._agency:getTime()
	local gains = {}
	for _, hero in ipairs(heroes) do
		local person = self._data.people[hero.id]
		local experience = math.floor(trained / #heroes)
		local levels = Growth.gain(person, experience, self._random:asFunction())
		table.insert(gains, { person = person, experience = experience, levels = levels })
		if levels > 0 then
			Log.info("Hero levelled up", { id = hero.id, level = person.level })
		end
		Condition.record(person, hero.health, now)
		if hero.health <= 0 then
			person.injuredUntil = now + lasts
			Log.info("Hero injured", { id = hero.id, minutes = lasts })
		end
	end

	return gains
end

--- What to save. It is the live state, so write it out before changing the campaign again.
---@param self Campaign
---@return CampaignData
function Campaign:toData()
	self._data.randomState = self._random:getState()
	return self._data
end

---@param self Campaign
---@return Organisation
function Campaign:getPlayerOrganisation()
	return self._data.organisations[self._data.playerId]
end

--- The world's Hope and Chaos and the player's money
---@param self Campaign
---@return Standings
function Campaign:getStandings()
	return self._standings
end

--- The agency's time and calls
---@param self Campaign
---@return Agency
function Campaign:getAgency()
	return self._agency
end

--- The map of the area the agency watches
---@param self Campaign
---@return AreaMap
function Campaign:getArea()
	return maps[self._headquarters:getBuilding()]
end

--- The building, its upgrades and the jobs under way
---@param self Campaign
---@return Headquarters
function Campaign:getHeadquarters()
	return self._headquarters
end

--- The player's people, in the order they were first known
---@param self Campaign
---@return Person[]
function Campaign:getPlayerPeople()
	return self._roster:getTeam()
end

--- Who is on the team and who is for hire
---@param self Campaign
---@return Roster
function Campaign:getRoster()
	return self._roster
end

return Campaign
