--- What people can do beyond walking and saving civilians. An ability is saved by its ID, so an ID
--- is never reused or renamed.

---@alias AbilityId "basic_strike"|"jab"|"punch"|"shock_palm"|"haymaker"|"guard"|"parry"|"iron_guard"|"stone_skin"|"first_aid"|"bandage"|"field_medicine"|"mending_touch"
--- An offensive ability attacks, a defensive one guards and a healing one gets downed friends up and
--- may restore health
---@alias AbilityKind "offensive"|"defensive"|"healing"

--- What using an ability takes: Stamina for the physical, which comes back during an incident, and
--- Focus for the specialist, which does not
---@alias AbilityResource "stamina"|"focus"

---@class Ability
---@field name string
---@field kind AbilityKind
---@field stat StatName? What makes it stronger or weaker
---@field resource AbilityResource
---@field cost number How much of it is spent: by each attack, by each hit blocked, or by each second of healing
---@field power number Damage, or health restored a second, at an average stat. A defensive one multiplies the chance of avoiding a hit by this.

---@type table<AbilityId, Ability>
return {
	basic_strike = { resource = "stamina", name = "Basic strike", kind = "offensive", stat = "strength", power = 6, cost = 8 },
	jab = { resource = "stamina", name = "Jab", kind = "offensive", stat = "dexterity", power = 9, cost = 10 },
	punch = { resource = "stamina", name = "Punch", kind = "offensive", stat = "strength", power = 12, cost = 16 },
	shock_palm = { resource = "focus", name = "Shock palm", kind = "offensive", stat = "intelligence", power = 15, cost = 24 },
	haymaker = { resource = "stamina", name = "Haymaker", kind = "offensive", stat = "strength", power = 18, cost = 32 },

	guard = { resource = "stamina", name = "Guard", kind = "defensive", power = 2, cost = 4 },
	parry = { resource = "stamina", name = "Parry", kind = "defensive", power = 2.5, cost = 5 },
	iron_guard = { resource = "stamina", name = "Iron guard", kind = "defensive", power = 3, cost = 6 },
	stone_skin = { resource = "focus", name = "Stone skin", kind = "defensive", power = 4, cost = 8 },

	first_aid = { resource = "stamina", name = "First aid", kind = "healing", power = 0, cost = 5 },
	bandage = { resource = "focus", name = "Bandage", kind = "healing", stat = "wisdom", power = 5, cost = 8 },
	field_medicine = { resource = "focus", name = "Field medicine", kind = "healing", stat = "wisdom", power = 8, cost = 12 },
	mending_touch = { resource = "focus", name = "Mending touch", kind = "healing", stat = "charisma", power = 12, cost = 18 },
}
