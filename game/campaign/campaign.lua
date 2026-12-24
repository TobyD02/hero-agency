local class = require("core.class")
local Log = require("core.log")
local Random = require("core.random")
local config = require("game.config.campaign")
local stakes = require("game.config.stakes")
local teamConfig = require("game.config.team")
local Roster = require("game.campaign.roster")
local Standings = require("game.campaign.standings")
local Condition = require("game.people.condition")
local Growth = require("game.people.growth")
local Agency = require("game.agency.agency")
local agencyConfig = require("game.config.agency")
local neighbourhood = require("game.content.maps.neighbourhood")

---@class Organisation
---@field id integer
---@field name string
---@field money integer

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
local Campaign = class()

---@param data CampaignData
---@param random Random
---@return Campaign
local function make(data, random)
	local self = setmetatable({ _data = data, _random = random }, Campaign) --[[@as Campaign]]
	self._standings = Standings.new(data)
	self._roster = Roster.new(data, random, function()
		return self:takeId()
	end)
	self._agency = Agency.new(data.agency, agencyConfig, neighbourhood, {
		takeId = function()
			return self:takeId()
		end,
		callIgnored = function(call)
			self._standings:callIgnored(call.difficulty)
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
	})
	return self
end

--- The next ID, for anything that is saved
---@param self Campaign
---@return integer
function Campaign:takeId()
	local id = self._data.nextId
	self._data.nextId = id + 1
	return id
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

	local people = self._roster:addPeople(config.startingHeroes + teamConfig.startingCandidates)
	for index = 1, config.startingHeroes do
		people[index].organisationId = organisation.id
	end

	return self
end

--- The campaign a save holds, or nil with the reason if it is not one this game can play
---@param data table
---@return Campaign? campaign
---@return string? problem
function Campaign.restore(data)
	if data.version ~= config.saveVersion then
		return nil, "the save is version " .. tostring(data.version)
	end
	for _, field in ipairs({ "nextId", "randomState", "playerId", "hope", "chaos" }) do
		if type(data[field]) ~= "number" then
			return nil, "the save has no " .. field
		end
	end
	for _, field in ipairs({ "organisations", "people" }) do
		if type(data[field]) ~= "table" then
			return nil, "the save has no " .. field
		end
	end
	if not data.organisations[data.playerId] then
		return nil, "the save has no player's organisation"
	end
	local problem = Agency.problemWith(data.agency)
	if problem then
		return nil, problem
	end

	for _, person in pairs(data.people) do
		Growth.learnBasics(person)
	end

	return make(data --[[@as CampaignData]], Random.new(data.randomState))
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
	return Condition.healthOf(person, self._agency:getTime())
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
	local now = self._agency:getTime()
	local gains = {}
	for _, hero in ipairs(heroes) do
		local person = self._data.people[hero.id]
		local experience = math.floor(shared / #heroes)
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
	return neighbourhood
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
