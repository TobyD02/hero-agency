--- The kinds of character that can be in an incident

---@class Character
---@field health number
---@field damage number Health taken off by each attack
---@field attackInterval number Seconds between attacks
---@field speed number Tiles per second
---@field sight number How far it looks for an enemy to go after, in tiles of walking

---@type table<"hero"|"villain"|"boss", Character>
return {
	hero = { health = 100, damage = 12, attackInterval = 0.8, speed = 5, sight = 7 },
	villain = { health = 50, damage = 5, attackInterval = 1, speed = 3.5, sight = 7 },
	boss = { health = 300, damage = 10, attackInterval = 1, speed = 3, sight = 7 },
}
