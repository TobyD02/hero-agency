local class = require("core.class")
local Defence = require("game.people.defence")
local Resources = require("game.people.resources")
local config = require("game.config.people")

--- What a character is like in an incident, with any buffs on its stats counted. A buffed stat
--- changes ability strength, the chance of avoiding a hit, speed and how fast Stamina comes back,
--- but not the most health, Stamina or Focus.
---@class Attributes
---@field _character Character
---@field _bonus table<StatName, number> Points added by buffs
local Attributes = class()

---@param character Character
---@return Attributes
function Attributes.new(character)
	return setmetatable({ _character = character, _bonus = {} }, Attributes) --[[@as Attributes]]
end

--- What it is without buffs
---@param self Attributes
---@return Character
function Attributes:getCharacter()
	return self._character
end

--- Replaces what buffs add
---@param self Attributes
---@param bonus table<StatName, number>
function Attributes:setBonus(bonus)
	self._bonus = bonus
end

---@param self Attributes
---@param stat StatName
---@return number points
function Attributes:getBonus(stat)
	return self._bonus[stat] or 0
end

---@param self Attributes
---@return Stats
function Attributes:_stats()
	local stats = {}
	for name, value in pairs(self._character.stats) do
		stats[name] = value + self:getBonus(name)
	end

	return stats
end

---@param self Attributes
---@return number chance Before any block
function Attributes:getAvoidChance()
	local character = self._character
	-- In proportion, as villains are not worked out from their stats
	return character.avoidChance * Defence.avoidChance(self:_stats()) / Defence.avoidChance(character.stats)
end

---@param self Attributes
---@return number tiles A second
function Attributes:getSpeed()
	return self._character.speed + self:getBonus("dexterity") * config.speedPerDexterity
end

--- How much faster than usual Stamina comes back
---@param self Attributes
---@return number
function Attributes:getRecoveryScale()
	local _, recovery = Resources.derive(self:_stats())
	local _, usual = Resources.derive(self._character.stats)
	return recovery / usual
end

--- An ability as strong as the stats now make it
---@param self Attributes
---@param ability CharacterAbility
---@return CharacterAbility ability The one given, if no buff changes it
function Attributes:boost(ability)
	local stat = ability.stat
	if not stat or self:getBonus(stat) == 0 then
		return ability
	end

	local boosted = {}
	for key, value in pairs(ability) do
		boosted[key] = value
	end
	local base = self._character.stats[stat]
	boosted.strength = ability.strength * (base + self:getBonus(stat)) / base
	if ability.kind == "buff" then
		boosted.strength = math.floor(boosted.strength + 0.5)
	end

	return boosted --[[@as CharacterAbility]]
end

--- Whether raising a stat would do anything for it: a physical one always does, and another only
--- with an ability that goes by it
---@param self Attributes
---@param stat StatName
---@return boolean
function Attributes:gainsFrom(stat)
	for _, name in ipairs(config.staminaStats) do
		if name == stat then
			return true
		end
	end
	for _, ability in ipairs(self._character.abilities) do
		if ability.stat == stat then
			return true
		end
	end

	return false
end

return Attributes
