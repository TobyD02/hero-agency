--- The six stats of a person, in the order they are listed

---@alias StatName "strength"|"dexterity"|"constitution"|"intelligence"|"wisdom"|"charisma"
---@alias Stats table<StatName, integer>

---@type { name: StatName, short: string }[]
return {
	{ name = "strength", short = "STR" },
	{ name = "dexterity", short = "DEX" },
	{ name = "constitution", short = "CON" },
	{ name = "intelligence", short = "INT" },
	{ name = "wisdom", short = "WIS" },
	{ name = "charisma", short = "CHA" },
}
