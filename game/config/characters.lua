--- The kinds of character that can be in an incident
local abilities = require("game.content.abilities")
local Resources = require("game.people.resources")
local Roles = require("game.people.roles")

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
---@field attack AbilityId? The attack it starts with in use, if not its strongest
---@field type VillainType? Which kind of villain it is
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

---@alias VillainType "thug"|"brute"|"medic"

---@class Characters
---@field hero HeroBasics
---@field villains table<VillainType, Character>
---@field mix VillainType[] The types of an incident's villains in order, starting again at the end
---@field boss Character

--- Villains and civilians are not generated, so their stats are set here. So far only their Stamina and
--- Focus come from them.
---@type Stats
local ordinary = { strength = 10, dexterity = 10, constitution = 10, intelligence = 10, wisdom = 10, charisma = 10 }
local stamina, staminaRecovery, focus = Resources.derive(ordinary)

--- One of the abilities as a villain has it, with the strength given here and not worked from stats
---@param id AbilityId
---@param strength number?
---@return CharacterAbility
local function villainAbility(id, strength)
	local ability = abilities[id]
	return { id = id, name = ability.name, kind = ability.kind, strength = strength or ability.power, range = ability.range, resource = ability.resource, cost = ability.cost }
end

--- A role's priorities as a villain has them. Villains save no civilians, and do not get each other
--- up, which would have one defeated twice.
---@param id RoleId
---@return ActionPriorities
local function villainPriorities(id)
	local priorities = {}
	for action, priority in pairs(Roles.get(id).priorities) do
		if action ~= "save" and action ~= "revive" then
			priorities[action] = priority
		end
	end

	return priorities
end

---@type Prey
local opportunist = { hurt = 4, exposed = 8, healer = 3, switch = 1.5 }

---@class VillainStats
---@field type VillainType? Left out for the boss
---@field role RoleId
---@field health number
---@field speed number
---@field avoidChance number
---@field abilities CharacterAbility[]

--- What all villains share, around what sets one apart
---@param values VillainStats
---@return Character
local function villain(values)
	return {
		type = values.type,
		health = values.health,
		attackInterval = 1,
		speed = values.speed,
		sight = 7,
		avoidChance = values.avoidChance,
		stamina = stamina,
		staminaRecovery = staminaRecovery,
		focus = focus,
		abilities = values.abilities,
		priorities = villainPriorities(values.role),
		prey = opportunist,
	}
end

---@type Characters
return {
	-- Heroes go to anyone in a room that has been entered, however far
	hero = { attackInterval = 0.8, sight = math.huge },
	villains = {
		thug = villain({ type = "thug", role = "damage", health = 50, speed = 3.5, avoidChance = 0.07, abilities = { villainAbility("basic_strike", 5), villainAbility("taunt") } }),
		brute = villain({ type = "brute", role = "tank", health = 80, speed = 3, avoidChance = 0.07, abilities = { villainAbility("basic_strike", 4), villainAbility("guard"), villainAbility("taunt") } }),
		medic = villain({ type = "medic", role = "healer", health = 40, speed = 3.5, avoidChance = 0.07, abilities = { villainAbility("basic_strike", 3), villainAbility("bandage", 4) } }),
	},
	-- One or two villains are all thugs, so that small incidents stay simple
	mix = { "thug", "thug", "brute", "thug", "medic" },
	boss = villain({ role = "damage", health = 300, speed = 3, avoidChance = 0.12, abilities = { villainAbility("basic_strike", 10), villainAbility("taunt") } }),
}
