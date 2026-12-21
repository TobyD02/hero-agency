--- The kinds of character that can be in an incident

--- An ability as a character has it
---@class CharacterAbility
---@field id AbilityId
---@field name string
---@field kind AbilityKind
---@field strength number Damage, or health restored a second. A defensive one multiplies the chance of avoiding a hit by this.

---@class Character
---@field health number
---@field attackInterval number Seconds between attacks
---@field speed number Tiles per second
---@field sight number How far it looks for an enemy to go after, in tiles of walking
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

---@param damage number
---@return CharacterAbility[]
local function strikes(damage)
	return { { id = "basic_strike", name = "Basic strike", kind = "offensive", strength = damage } }
end

---@type Characters
return {
	hero = { attackInterval = 0.8, sight = 7 },
	villain = { health = 50, attackInterval = 1, speed = 3.5, sight = 7, avoidChance = 0.07, abilities = strikes(5) },
	boss = { health = 300, attackInterval = 1, speed = 3, sight = 7, avoidChance = 0.12, abilities = strikes(10) },
}
