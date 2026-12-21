--- The kinds of character that can be in an incident
local abilities = require("game.content.abilities")
local Focus = require("game.people.focus")

--- An ability as a character has it
---@class CharacterAbility
---@field id AbilityId
---@field name string
---@field kind AbilityKind
---@field strength number Damage, or health restored a second. A defensive one multiplies the chance of avoiding a hit by this.
---@field cost number Focus spent: by each attack, by each hit blocked, or by each second of support

---@class Character
---@field health number
---@field focus number The most Focus it can hold
---@field focusRecovery number Focus that comes back each second
---@field attackInterval number Seconds between attacks
---@field speed number Tiles per second
---@field sight number How far it looks for someone to fight or support, in tiles of walking
---@field avoidChance number Chance, from 0 to 1, that a hit on it misses
---@field abilities CharacterAbility[]

--- The rest of what a hero can do comes from their stats (`game/people/profile.lua`)
---@class HeroBasics
---@field attackInterval number
---@field sight number

---@class Characters
---@field hero HeroBasics
---@field villain Character
---@field boss Character
---@field civilian Bystander

--- Someone who only needs saving
---@class Bystander
---@field focus number
---@field focusRecovery number

--- Villains and civilians are not generated, so their stats are set here. So far only their Focus
--- comes from them.
---@type Stats
local ordinary = { strength = 10, dexterity = 10, constitution = 10, intelligence = 10, wisdom = 10, charisma = 10 }
local focus, focusRecovery = Focus.derive(ordinary)

---@param damage number
---@return CharacterAbility[]
local function strikes(damage)
	local cost = abilities.basic_strike.cost
	return { { id = "basic_strike", name = "Basic strike", kind = "offensive", strength = damage, cost = cost } }
end

---@type Characters
return {
	-- Heroes go to anyone in a room that has been entered, however far
	hero = { attackInterval = 0.8, sight = math.huge },
	villain = { health = 50, attackInterval = 1, speed = 3.5, sight = 7, avoidChance = 0.07, focus = focus, focusRecovery = focusRecovery, abilities = strikes(5) },
	boss = { health = 300, attackInterval = 1, speed = 3, sight = 7, avoidChance = 0.12, focus = focus, focusRecovery = focusRecovery, abilities = strikes(10) },
	civilian = { focus = focus, focusRecovery = focusRecovery },
}
