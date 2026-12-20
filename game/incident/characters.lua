--- The kinds of character that can be in an incident

---@class Character
---@field health number
---@field damage number Health taken off by each attack
---@field attackInterval number Seconds between attacks
---@field speed number Tiles per second

---@type table<"hero"|"villain", Character>
return {
	hero = { health = 100, damage = 12, attackInterval = 0.8, speed = 5 },
	villain = { health = 50, damage = 5, attackInterval = 1, speed = 3.5 },
}
