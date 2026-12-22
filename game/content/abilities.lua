--- What people can do beyond walking and saving civilians. An ability is saved by its ID, so an ID
--- is never reused or renamed.

---@alias AbilityId "basic_strike"|"jab"|"punch"|"shock_palm"|"haymaker"|"guard"|"parry"|"iron_guard"|"stone_skin"|"first_aid"|"bandage"|"field_medicine"|"mending_touch"|"taunt"|"goad"|"war_cry"|"embolden"|"quicken"|"fortify"|"clarity"|"insight"|"inspire"
--- An offensive ability attacks, a defensive one guards and a healing one gets downed friends up and
--- may restore health. A support one is used on others for a time: so far a taunt, which makes
--- enemies go for the user. A buff raises one of a friend's stats for a time, and is used by the
--- support action too.
---@alias AbilityKind "offensive"|"defensive"|"healing"|"support"|"buff"

--- What using an ability takes: Stamina for the physical, which comes back during an incident, and
--- Focus for the specialist, which does not
---@alias AbilityResource "stamina"|"focus"

---@class Ability
---@field name string
---@field kind AbilityKind
---@field stat StatName? What makes it stronger or weaker
---@field resource AbilityResource
---@field cost number How much of it is spent: by each attack, by each hit blocked, or by each second of healing, or by each use of support
---@field power number Damage, or health restored a second, at an average stat. A defensive one multiplies the chance of avoiding a hit by this. A support one lasts this many seconds, and a buff raises its stat by this many points.
---@field range number? How many tiles of walking away a support one or a buff reaches
---@field boost StatName? The stat a buff raises
---@field duration number? Seconds a buff lasts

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

	taunt = { resource = "focus", name = "Taunt", kind = "support", power = 10, range = 7, cost = 8 },
	goad = { resource = "focus", name = "Goad", kind = "support", power = 14, range = 9, cost = 12 },
	war_cry = { resource = "focus", name = "War cry", kind = "support", power = 18, range = 11, cost = 18 },

	embolden = { resource = "focus", name = "Embolden", kind = "buff", stat = "charisma", boost = "strength", power = 4, duration = 15, range = 7, cost = 10 },
	quicken = { resource = "focus", name = "Quicken", kind = "buff", stat = "charisma", boost = "dexterity", power = 4, duration = 15, range = 7, cost = 10 },
	fortify = { resource = "focus", name = "Fortify", kind = "buff", stat = "wisdom", boost = "constitution", power = 4, duration = 15, range = 7, cost = 10 },
	clarity = { resource = "focus", name = "Clarity", kind = "buff", stat = "wisdom", boost = "intelligence", power = 4, duration = 15, range = 7, cost = 10 },
	insight = { resource = "focus", name = "Insight", kind = "buff", stat = "charisma", boost = "wisdom", power = 4, duration = 15, range = 7, cost = 10 },
	inspire = { resource = "focus", name = "Inspire", kind = "buff", stat = "wisdom", boost = "charisma", power = 4, duration = 15, range = 7, cost = 10 },
}
