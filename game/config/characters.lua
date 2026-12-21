--- The kinds of character that can be in an incident

---@class Character
---@field health number
---@field damage number Health taken off by each attack
---@field attackInterval number Seconds between attacks
---@field speed number Tiles per second
---@field sight number How far it looks for an enemy to go after, in tiles of walking
---@field healRate number? Health a second restored when healing. Only those that heal have it.
---@field blockReduction number? Share of each hit not taken when blocking. Only those that block have it.

--- The rest of what a hero can do comes from their stats (`game/people/profile.lua`)
---@class HeroBasics
---@field attackInterval number
---@field sight number

---@class Characters
---@field hero HeroBasics
---@field villain Character
---@field boss Character

---@type Characters
return {
	hero = { attackInterval = 0.8, sight = 7 },
	villain = { health = 50, damage = 5, attackInterval = 1, speed = 3.5, sight = 7 },
	boss = { health = 300, damage = 10, attackInterval = 1, speed = 3, sight = 7 },
}
