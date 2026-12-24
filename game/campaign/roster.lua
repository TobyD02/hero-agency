local class = require("core.class")
local Log = require("core.log")
local config = require("game.config.team")
local PeopleGenerator = require("game.people.generator")
local Condition = require("game.people.condition")

--- The people the agency knows of: who is on the player's team and who is for hire, which is anyone
--- in no organisation. It works on the campaign's data, which is what is saved.
---@class Roster
---@field _data CampaignData
---@field _random Random
---@field _takeId fun(): integer
---@field _mostHeroes fun(): integer How many the team can hold
local Roster = class()

---@param data CampaignData
---@param random Random
---@param takeId fun(): integer
---@param mostHeroes fun(): integer How many the team can hold
---@return Roster
function Roster.new(data, random, takeId, mostHeroes)
	local fields = { _data = data, _random = random, _takeId = takeId, _mostHeroes = mostHeroes }
	local self = setmetatable(fields, Roster)
	return self --[[@as Roster]]
end

--- The people of one organisation, or of none, in the order they were first known
---@param self Roster
---@param organisationId integer?
---@return Person[]
function Roster:_peopleOf(organisationId)
	local people = {}
	for _, person in pairs(self._data.people) do
		if person.organisationId == organisationId then
			table.insert(people, person)
		end
	end
	table.sort(people, function(a, b)
		return a.id < b.id
	end)

	return people
end

---@param self Roster
---@return Person[]
function Roster:getTeam()
	return self:_peopleOf(self._data.playerId)
end

---@param self Roster
---@return Person[]
function Roster:getCandidates()
	return self:_peopleOf(nil)
end

--- Makes new people, who start for hire
---@param self Roster
---@param count integer
---@return Person[]
function Roster:addPeople(count)
	local taken = {}
	for _, person in pairs(self._data.people) do
		taken[person.firstName .. " " .. person.lastName] = true
	end

	local people = PeopleGenerator.generate(count, self._random:asFunction(), taken)
	for _, person in ipairs(people) do
		person.id = self._takeId()
		self._data.people[person.id] = person
	end

	return people
end

--- Someone new becomes known, unless there are enough for hire already
---@param self Roster
---@return Person?
function Roster:addNewcomer()
	if #self:getCandidates() >= config.mostCandidates then
		return nil
	end

	local person = self:addPeople(1)[1]
	Log.info("Newcomer for hire", { id = person.id })
	return person
end

---@param self Roster
---@return Organisation
function Roster:_organisation()
	return self._data.organisations[self._data.playerId]
end

--- What the team is paid each day
---@param self Roster
---@return integer
function Roster:getWageBill()
	return #self:getTeam() * config.dailyWage
end

--- Pays the team, with what money there is if that is less
---@param self Roster
---@return integer paid
function Roster:payWages()
	local organisation = self:_organisation()
	local paid = math.min(organisation.money, self:getWageBill())
	organisation.money = organisation.money - paid
	Log.info("Wages paid", { paid = paid, money = organisation.money })
	return paid
end

--- Whether there is the money to hire someone
---@param self Roster
---@return boolean
function Roster:canAffordToHire()
	return self:_organisation().money >= config.hiringCost
end

--- How many the team can hold. A team over it, from before there was a limit, keeps everyone.
---@param self Roster
---@return integer
function Roster:getMostHeroes()
	return self._mostHeroes()
end

--- Whether there is a place on the team for someone more
---@param self Roster
---@return boolean
function Roster:hasRoom()
	return #self:getTeam() < self:getMostHeroes()
end

--- Takes someone who is for hire onto the team, for the hiring cost, if there is room
---@param self Roster
---@param id integer
---@return boolean hired
function Roster:hire(id)
	local person = self._data.people[id]
	if not person or person.organisationId or not self:hasRoom() or not self:canAffordToHire() then
		Log.debug("Hire refused", { id = id })
		return false
	end

	local organisation = self:_organisation()
	organisation.money = organisation.money - config.hiringCost
	person.organisationId = organisation.id
	Log.info("Hired", { id = id, money = organisation.money })
	return true
end

--- Someone new joins the team at no cost, room or not
---@param self Roster
---@return Person
function Roster:addFreeHero()
	local person = self:addPeople(1)[1]
	person.organisationId = self._data.playerId
	Log.info("Joined for free", { id = person.id })
	return person
end

--- Makes everyone known fit and at full health, those for hire included
---@param self Roster
function Roster:recoverEveryone()
	for _, person in pairs(self._data.people) do
		Condition.recover(person)
	end
	Log.info("Everyone recovered")
end

--- Whether someone can be let go: they are on the team, and not the last of it
---@param self Roster
---@param id integer
---@return boolean
function Roster:canDismiss(id)
	local person = self._data.people[id]
	return person ~= nil and person.organisationId == self._data.playerId and #self:getTeam() > 1
end

--- Lets someone go, who is then for hire again
---@param self Roster
---@param id integer
---@return boolean dismissed
function Roster:dismiss(id)
	if not self:canDismiss(id) then
		Log.debug("Dismissal refused", { id = id })
		return false
	end

	self._data.people[id].organisationId = nil
	Log.info("Dismissed", { id = id })
	return true
end

return Roster
