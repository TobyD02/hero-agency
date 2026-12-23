local config = require("game.config.growth")
local peopleConfig = require("game.config.people")

--- How a person gains experience and levels, spends the points they give and takes up the abilities
--- offered at some of them
local Growth = {}

--- The experience it takes to reach the next level from this one
---@param level integer
---@return integer
function Growth.needed(level)
	return math.floor(config.firstLevelExperience * config.levelExperienceGrowth ^ (level - 1))
end

---@param list AbilityId[]
---@param id AbilityId
---@return integer? index
local function indexOf(list, id)
	for index, entry in ipairs(list) do
		if entry == id then
			return index
		end
	end
end

--- The abilities that set someone apart, as everyone has the basic ones
---@param person Person
---@return AbilityId[]
function Growth.extraAbilities(person)
	local extra = {}
	for _, id in ipairs(person.abilities) do
		if not indexOf(peopleConfig.basicAbilities, id) then
			table.insert(extra, id)
		end
	end

	return extra
end

--- Whether an ability must be given up to take another
---@param person Person
---@return boolean
function Growth.isFull(person)
	return #Growth.extraAbilities(person) >= peopleConfig.mostExtraAbilities
end

--- Abilities at random that the person doesn't have, to choose from
---@param person Person
---@param random RandomInteger
---@return AbilityId[]
local function makeOffer(person, random)
	local pool = {}
	for _, id in ipairs(peopleConfig.abilityChoices) do
		if not indexOf(person.abilities, id) then
			table.insert(pool, id)
		end
	end

	local offer = {}
	while #offer < config.offerSize and #pool > 0 do
		table.insert(offer, table.remove(pool, random(1, #pool)))
	end

	return offer
end

--- Takes a person up one level, with its stat points and any offer of abilities
---@param person Person
---@param random RandomInteger What is offered at a level that offers abilities
local function levelUp(person, random)
	person.level = person.level + 1
	person.unspentPoints = person.unspentPoints + config.pointsPerLevel
	if config.offerLevels[person.level] then
		table.insert(person.offers, makeOffer(person, random))
	end
end

--- Takes a person up to a level with no experience to earn, as a villain is made at one
---@param person Person
---@param level integer
---@param random RandomInteger
function Growth.raise(person, level, random)
	while person.level < math.min(level, config.mostLevel) do
		levelUp(person, random)
	end
end

--- Gives a person experience, taking them up as many levels as it covers. At the last level there is
--- nothing more to gain.
---@param person Person
---@param experience integer
---@param random RandomInteger What is offered at a level that offers abilities
---@return integer levels How many they went up
function Growth.gain(person, experience, random)
	local levels = 0
	person.experience = person.experience + experience
	while person.level < config.mostLevel and person.experience >= Growth.needed(person.level) do
		person.experience = person.experience - Growth.needed(person.level)
		levelUp(person, random)
		levels = levels + 1
	end
	if person.level >= config.mostLevel then
		person.experience = 0
	end

	return levels
end

--- Puts one unspent point into a stat
---@param person Person
---@param stat StatName
---@return boolean spent
function Growth.spend(person, stat)
	if person.unspentPoints < 1 then
		return false
	end

	person.unspentPoints = person.unspentPoints - 1
	person.stats[stat] = person.stats[stat] + 1
	return true
end

--- Takes an ability from the oldest offer, which is then over
---@param person Person
---@param id AbilityId
---@param replaced AbilityId? The one given up for it, needed once the person can hold no more
---@return boolean taken
function Growth.take(person, id, replaced)
	local offer = person.offers[1]
	if not offer or not indexOf(offer, id) then
		return false
	end

	if Growth.isFull(person) then
		if not replaced or not indexOf(Growth.extraAbilities(person), replaced) then
			return false
		end
		person.abilities[indexOf(person.abilities, replaced)] = id
	else
		table.insert(person.abilities, id)
	end
	table.remove(person.offers, 1)

	-- A later offer can't offer what they now have
	for index = #person.offers, 1, -1 do
		local later = person.offers[index]
		local same = indexOf(later, id)
		if same then
			table.remove(later, same)
		end
		if #later == 0 then
			table.remove(person.offers, index)
		end
	end

	return true
end

--- Has a saved person forget any ability there no longer is
---@param person Person
local function forgetRetired(person)
	for index = #person.abilities, 1, -1 do
		if peopleConfig.retiredAbilities[person.abilities[index]] then
			table.remove(person.abilities, index)
		end
	end
	if person.setup and peopleConfig.retiredAbilities[person.setup.sneak] then
		person.setup.sneak = nil
	end
end

--- Brings a saved person's abilities up to date: they lose any there no longer is and gain any basic
--- one they lack, as one saved before there was one does
---@param person Person
function Growth.learnBasics(person)
	forgetRetired(person)
	for _, id in ipairs(peopleConfig.basicAbilities) do
		if not indexOf(person.abilities, id) then
			table.insert(person.abilities, id)
		end
	end
end

--- Turns down the oldest offer
---@param person Person
function Growth.decline(person)
	table.remove(person.offers, 1)
end

return Growth
