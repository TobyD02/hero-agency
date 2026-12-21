--- What people can do beyond walking and saving civilians. An ability is saved by its ID, so an ID
--- is never reused or renamed.

---@alias AbilityId "basic_strike"|"jab"|"punch"|"shock_palm"|"haymaker"|"guard"|"parry"|"iron_guard"|"stone_skin"|"first_aid"|"bandage"|"field_medicine"|"mending_touch"
--- An offensive ability attacks, a defensive one guards and a support one gets downed friends up and
--- may restore health
---@alias AbilityKind "offensive"|"defensive"|"support"

---@class Ability
---@field name string
---@field kind AbilityKind
---@field stat StatName? What makes it stronger or weaker
---@field power number Damage, or health restored a second, at an average stat. A defensive one multiplies the chance of avoiding a hit by this.

---@type table<AbilityId, Ability>
return {
	basic_strike = { name = "Basic strike", kind = "offensive", stat = "strength", power = 6 },
	jab = { name = "Jab", kind = "offensive", stat = "dexterity", power = 9 },
	punch = { name = "Punch", kind = "offensive", stat = "strength", power = 12 },
	shock_palm = { name = "Shock palm", kind = "offensive", stat = "intelligence", power = 15 },
	haymaker = { name = "Haymaker", kind = "offensive", stat = "strength", power = 18 },

	guard = { name = "Guard", kind = "defensive", power = 2 },
	parry = { name = "Parry", kind = "defensive", power = 2.5 },
	iron_guard = { name = "Iron guard", kind = "defensive", power = 3 },
	stone_skin = { name = "Stone skin", kind = "defensive", power = 4 },

	first_aid = { name = "First aid", kind = "support", power = 0 },
	bandage = { name = "Bandage", kind = "support", stat = "wisdom", power = 5 },
	field_medicine = { name = "Field medicine", kind = "support", stat = "wisdom", power = 8 },
	mending_touch = { name = "Mending touch", kind = "support", stat = "charisma", power = 12 },
}
