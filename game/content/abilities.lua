--- What people can do beyond walking and saving civilians. An ability is saved by its ID, so an ID
--- is never reused or renamed.

---@alias AbilityId "basic_strike"|"punch"|"guard"|"first_aid"
--- An offensive ability attacks, a defensive one guards and a support one heals
---@alias AbilityKind "offensive"|"defensive"|"support"

---@class Ability
---@field name string
---@field kind AbilityKind
---@field stat StatName? What makes it stronger or weaker
---@field power number What it does at an average stat. A defensive one multiplies the chance of avoiding a hit by this.

---@type table<AbilityId, Ability>
return {
	basic_strike = { name = "Basic strike", kind = "offensive", stat = "strength", power = 6 },
	punch = { name = "Punch", kind = "offensive", stat = "strength", power = 12 },
	guard = { name = "Guard", kind = "defensive", power = 3 },
	first_aid = { name = "First aid", kind = "support", stat = "wisdom", power = 8 },
}
