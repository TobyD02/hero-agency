--- The kinds of character that can be in an incident
--- An ability as a character has it
---@class CharacterAbility
---@field id AbilityId
---@field name string
---@field kind AbilityKind
---@field strength number Damage, or health restored a use. A defensive one multiplies the chance of avoiding a hit by this.
---@field resource AbilityResource
---@field cost number How much of it is spent: by each attack, by each hit blocked, or by each use of healing or support
---@field range number? How many tiles of walking away a support one or a buff reaches
---@field stat StatName? The stat that makes it stronger or weaker
---@field boost StatName? The stat a buff raises
---@field duration number? Seconds a buff or a sneak lasts
---@field cooldown number Seconds before it can be used again

---@class Character
---@field stats Stats Buffs raise these, and what comes of them
---@field health number
---@field stamina number The most Stamina it can hold
---@field staminaRecovery number Stamina that comes back each second
---@field focus number The most Focus it can hold
---@field speed number Tiles per second
---@field treatWithin number How far it goes to treat a friend, in tiles of walking
---@field avoidChance number Chance, from 0 to 1, that a hit on it misses
---@field abilities CharacterAbility[]
---@field priorities ActionPriorities What it does, until the player says otherwise
---@field reaction Reaction? What it does when attacked, until the player says otherwise. Without it, nothing.
---@field attack AbilityId? The attack it starts with in use, if not its strongest
---@field support AbilityId? The support ability or buff it starts with in use, if not its strongest taunt
---@field role RoleId? Civilians aside, everyone has one
---@field prey Prey? How it picks whom to attack. Without it, whoever is the shortest walk away.

--- What makes an enemy look like easy prey, each as the tiles of extra walking it is worth
---@class Prey
---@field hurt number For one with no health left, and less the more they have
---@field exposed number For one who avoids no hits, and less the more they avoid
---@field healer number For one who is healing or reviving
---@field switch number How much better another must look before it leaves the one it is after

--- The rest of what a hero can do comes from their stats (`game/people/profile.lua`), and villains
--- are set apart in `villains.lua`
---@class HeroBasics
---@field treatWithin number

---@class Characters
---@field hero HeroBasics

---@type Characters
return {
	-- Heroes go to a friend however far
	hero = { treatWithin = math.huge },
}
