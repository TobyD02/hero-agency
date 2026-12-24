local class = require("core.class")
local statList = require("game.people.stats")
local Vec2 = require("core.math.vec2")

--- Words rising from where something happened to a character
---@class FloatingText
---@field text string
---@field colour Colour
---@field position Vec2 In tiles
---@field age number Seconds
---@field rise number How far up it has floated, in UI units

---@class Flash
---@field colour Colour
---@field left number Seconds

--- What shows on the characters as they are hit, missed and healed
---@class HitEffects
---@field _floating FloatingText[]
---@field _flashes table<Unit, Flash>
local HitEffects = class()

local FLOAT_TIME = 0.8
--- Units a second
local RISE_SPEED = 30
local FLASH_TIME = 0.15
local HIT_TINT = { 1, 0.3, 0.3 }
local HEAL_TINT = { 0.4, 1, 0.4 }
local DAMAGE_COLOUR = { 1, 0.5, 0.4 }
local MISS_COLOUR = { 0.85, 0.85, 0.85 }
local TAUNT_COLOUR = { 1, 0.85, 0.3 }
local BUFF_COLOUR = { 0.6, 0.8, 1 }

---@return HitEffects
function HitEffects.new()
	return setmetatable({ _floating = {}, _flashes = {} }, HitEffects) --[[@as HitEffects]]
end

---@param self HitEffects
---@param target Unit
---@param text string
---@param colour Colour
function HitEffects:_float(target, text, colour)
	local x, y = target:getPosition():xy()
	table.insert(self._floating, { text = text, colour = colour, position = Vec2.new(x, y), age = 0, rise = 0 })
end

--- What each kind of event shows
---@type table<string, fun(effects: HitEffects, event: CombatEvent)>
local SHOW = {
	hit = function(effects, event)
		effects:_float(event.target, tostring(math.max(1, math.floor(event.amount + 0.5))), DAMAGE_COLOUR)
		effects._flashes[event.target] = { colour = HIT_TINT, left = FLASH_TIME }
	end,
	noticed = function(effects, event)
		effects:_float(event.target, "noticed", TAUNT_COLOUR)
	end,
	miss = function(effects, event)
		effects:_float(event.target, "miss", MISS_COLOUR)
	end,
	blocked = function(effects, event)
		effects:_float(event.target, "blocked", MISS_COLOUR)
	end,
	taunt = function(effects, event)
		for _, target in ipairs(event.targets) do
			effects:_float(target, "taunted", TAUNT_COLOUR)
		end
	end,
	buff = function(effects, event)
		for _, stat in ipairs(statList) do
			if stat.name == event.stat then
				effects:_float(event.target, "+" .. event.amount .. " " .. stat.short, BUFF_COLOUR)
			end
		end
	end,
	revive = function(effects, event)
		effects._flashes[event.target] = { colour = HEAL_TINT, left = FLASH_TIME }
	end,
	heal = function(effects, event)
		effects._flashes[event.target] = { colour = HEAL_TINT, left = FLASH_TIME }
	end,
}

---@param self HitEffects
---@param dt number Seconds of the incident's time
---@param events CombatEvent[] What has happened in that time
function HitEffects:update(dt, events)
	for index = #self._floating, 1, -1 do
		local floating = self._floating[index]
		floating.age = floating.age + dt
		floating.rise = floating.age * RISE_SPEED
		if floating.age >= FLOAT_TIME then
			table.remove(self._floating, index)
		end
	end

	for unit, flash in pairs(self._flashes) do
		flash.left = flash.left - dt
		if flash.left <= 0 then
			self._flashes[unit] = nil
		end
	end

	for _, event in ipairs(events) do
		SHOW[event.kind](self, event)
	end
end

---@param self HitEffects
---@return FloatingText[]
function HitEffects:getFloating()
	return self._floating
end

---@param self HitEffects
---@param unit Unit
---@return Colour? tint Nil unless it is flashing
function HitEffects:getTint(unit)
	local flash = self._flashes[unit]
	return flash and flash.colour
end

return HitEffects
