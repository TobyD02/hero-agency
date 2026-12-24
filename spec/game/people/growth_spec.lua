local Campaign = require("game.campaign.campaign")
local Growth = require("game.people.growth")
local Generator = require("game.people.generator")
local Profile = require("game.people.profile")
local Random = require("core.random")
local config = require("game.config.growth")

local random = Random.new(9):asFunction()

---@param person Person
---@param experience integer
---@return integer
local function gain(person, experience)
	return Growth.gain(person, experience, random)
end

--- Takes a person to the first level that offers an ability
---@param person Person
local function reachOffer(person)
	person.level = 4
	gain(person, Growth.needed(4))
end

---@return Person
local function newPerson()
	return Generator.generate(1, Random.new(3):asFunction())[1]
end

describe("Growth", function()
	it("starts a person at level 1 with nothing gained or to spend", function()
		local person = newPerson()

		assert.are.equal(1, person.level)
		assert.are.equal(0, person.experience)
		assert.are.equal(0, person.unspentPoints)
	end)

	it("takes a person up a level once they have enough, keeping the rest", function()
		local person = newPerson()

		assert.are.equal(0, gain(person, Growth.needed(1) - 1))
		assert.are.equal(1, gain(person, 6))

		assert.are.equal(2, person.level)
		assert.are.equal(5, person.experience)
		assert.are.equal(config.pointsPerLevel, person.unspentPoints)
	end)

	it("can take a person up several levels at once", function()
		local person = newPerson()

		assert.are.equal(2, gain(person, Growth.needed(1) + Growth.needed(2)))

		assert.are.equal(3, person.level)
		assert.are.equal(2 * config.pointsPerLevel, person.unspentPoints)
	end)

	it("stops at the last level", function()
		local person = newPerson()

		assert.are.equal(config.mostLevel - 1, gain(person, 1000000))
		assert.are.equal(0, gain(person, 1000000))

		assert.are.equal(config.mostLevel, person.level)
		assert.are.equal(0, person.experience)
	end)

	it("spends a point on a stat, only while there is one", function()
		local person = newPerson()
		local strength = person.stats.strength
		person.unspentPoints = 1

		assert.is_true(Growth.spend(person, "strength"))
		assert.is_false(Growth.spend(person, "strength"))

		assert.are.equal(strength + 1, person.stats.strength)
		assert.are.equal(0, person.unspentPoints)
	end)

	it("offers two abilities the person lacks at the levels that do", function()
		local person = newPerson()

		reachOffer(person)

		assert.are.equal(5, person.level)
		assert.are.equal(1, #person.offers)
		local offer = person.offers[1]
		assert.are.equal(config.offerSize, #offer)
		assert.are_not.equal(offer[1], offer[2])
		for _, id in ipairs(person.abilities) do
			assert.are_not.equal(id, offer[1])
			assert.are_not.equal(id, offer[2])
		end
	end)

	it("adds a taken ability while there is room, ending the offer", function()
		local person = newPerson()
		person.abilities = { "basic_strike", "guard", "first_aid", "jab" }
		person.offers = { { "punch", "parry" }, { "punch" } }

		assert.is_false(Growth.take(person, "haymaker"))
		assert.is_true(Growth.take(person, "punch"))

		assert.are.same({ "basic_strike", "guard", "first_aid", "jab", "punch" }, person.abilities)
		assert.are.same({}, person.offers)
	end)

	it("needs one given up to take another once there is no room, never a basic one", function()
		local person = newPerson()
		person.abilities = { "basic_strike", "guard", "first_aid", "jab", "parry", "bandage" }
		person.offers = { { "punch", "haymaker" } }

		assert.is_false(Growth.take(person, "punch"))
		assert.is_false(Growth.take(person, "punch", "guard"))
		assert.is_true(Growth.take(person, "punch", "parry"))

		assert.are.same({ "basic_strike", "guard", "first_aid", "jab", "punch", "bandage" }, person.abilities)
	end)

	it("drops an offer that is declined", function()
		local person = newPerson()
		reachOffer(person)
		local abilities = #person.abilities

		Growth.decline(person)

		assert.are.same({}, person.offers)
		assert.are.equal(abilities, #person.abilities)
	end)
end)

describe("Growth.learnBasics", function()
	it("gives only the basic abilities someone lacks", function()
		local person = { abilities = { "basic_strike", "guard", "first_aid", "punch" } }

		Growth.learnBasics(person --[[@as Person]])
		Growth.learnBasics(person --[[@as Person]])

		assert.are.same({ "basic_strike", "guard", "first_aid", "punch", "taunt" }, person.abilities)
	end)
end)

describe("A campaign saved with the basic sneak", function()
	it("loads without it", function()
		local data = Campaign.new(7):toData()
		---@type any
		local retired = "basic_sneak"
		for _, person in pairs(data.people) do
			table.insert(person.abilities, retired)
			person.setup = { priorities = { sneak = 1 }, sneak = retired }
		end

		local campaign = assert(Campaign.restore(data))

		for _, person in ipairs(campaign:getPlayerPeople()) do
			for _, id in ipairs(person.abilities) do
				assert.are_not.equal(retired, id)
			end
			assert.is_nil(person.setup.sneak)
			Profile.derive(person)
		end
	end)
end)
