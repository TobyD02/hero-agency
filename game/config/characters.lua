--- The kinds of character that can be in an incident
local abilities = require("game.content.abilities")
local Resources = require("game.people.resources")
local tactics = require("game.content.tactics")

--- An ability as a character has it
---@class CharacterAbility
---@field id AbilityId
---@field name string
---@field kind AbilityKind
---@field strength number Damage, or health restored a second. A defensive one multiplies the chance of avoiding a hit by this.
---@field resource AbilityResource
---@field cost number How much of it is spent: by each attack, by each hit blocked, or by each second of healing, or by each use of support
---@field range number? How many tiles of walking away a support one reaches

---@class Character
---@field health number
---@field stamina number The most Stamina it can hold
---@field staminaRecovery number Stamina that comes back each second
---@field focus number The most Focus it can hold
---@field attackInterval number Seconds between attacks
---@field speed number Tiles per second
---@field sight number How far it looks for someone to fight or support, in tiles of walking
---@field avoidChance number Chance, from 0 to 1, that a hit on it misses
---@field abilities CharacterAbility[]
---@field priorities ActionPriorities What it does, until the player says otherwise
---@field prey Prey? How it picks whom to attack. Without it, whoever is the shortest walk away.

--- What makes an enemy look like easy prey, each as the tiles of extra walking it is worth
---@class Prey
---@field hurt number For one with no health left, and less the more they have
---@field exposed number For one who avoids no hits, and less the more they avoid
---@field healer number For one who is healing or reviving
---@field switch number How much better another must look before it leaves the one it is after

--- The rest of what a hero can do comes from their stats (`game/people/profile.lua`)
---@class HeroBasics
---@field attackInterval number
---@field sight number

---@class Characters
---@field hero HeroBasics
---@field villain Character
---@field boss Character

--- Villains and civilians are not generated, so their stats are set here. So far only their Stamina and
--- Focus come from them.
---@type Stats
local ordinary = { strength = 10, dexterity = 10, constitution = 10, intelligence = 10, wisdom = 10, charisma = 10 }
local stamina, staminaRecovery, focus = Resources.derive(ordinary)

---@param damage number
---@return CharacterAbility[]
local function ordinaryAbilities(damage)
	local basic = abilities.basic_strike
	local taunt = abilities.taunt
	return {
		{ id = "basic_strike", name = "Basic strike", kind = "offensive", strength = damage, resource = basic.resource, cost = basic.cost },
		{ id = "taunt", name = taunt.name, kind = "support", strength = taunt.power, range = taunt.range, resource = taunt.resource, cost = taunt.cost },
	}
end

---@type Prey
local opportunist = { hurt = 4, exposed = 8, healer = 3, switch = 1.5 }

---@type Characters
return {
	-- Heroes go to anyone in a room that has been entered, however far
	hero = { attackInterval = 0.8, sight = math.huge },
	villain = { health = 50, attackInterval = 1, speed = 3.5, sight = 7, avoidChance = 0.07, stamina = stamina, staminaRecovery = staminaRecovery, focus = focus, abilities = ordinaryAbilities(5), priorities = tactics.villain, prey = opportunist },
	boss = { health = 300, attackInterval = 1, speed = 3, sight = 7, avoidChance = 0.12, stamina = stamina, staminaRecovery = staminaRecovery, focus = focus, abilities = ordinaryAbilities(10), priorities = tactics.villain, prey = opportunist },
}
