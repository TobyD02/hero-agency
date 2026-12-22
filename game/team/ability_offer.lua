local class = require("core.class")
local Log = require("core.log")
local look = require("game.config.look")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")
local abilities = require("game.content.abilities")
local AbilityText = require("game.people.ability_text")
local Advice = require("game.people.advice")
local Growth = require("game.people.growth")
local Profile = require("game.people.profile")

--- The abilities a person is offered, to take one or decline. One who can hold no more is then asked
--- which to give up.
---@class AbilityOffer
---@field _person Person
---@field _left number
---@field _top number
---@field _taking AbilityId? Chosen, and waiting for the one to give up
local AbilityOffer = class()

local WIDTH = 300
local BUTTON_HEIGHT = 30
--- A button and the line about its ability
local ENTRY_HEIGHT = 56
local TITLE_HEIGHT = 24

---@param person Person
---@param left number
---@param top number
---@return AbilityOffer
function AbilityOffer.new(person, left, top)
	local self = setmetatable({ _person = person, _left = left, _top = top }, AbilityOffer)
	return self --[[@as AbilityOffer]]
end

--- The buttons as things stand: an ability each, and the way out last
---@param self AbilityOffer
---@return { id: AbilityId?, button: Button, detail: string? }[]
function AbilityOffer:_entries()
	local offer = self._person.offers[1]
	if not offer then
		return {}
	end

	local ids = self._taking and Growth.extraAbilities(self._person) or offer
	local worked = Profile.derive(self._person).abilities
	local entries = {}
	---@param label string
	---@param id AbilityId?
	---@param detail string?
	local function add(label, id, detail)
		local top = self._top + TITLE_HEIGHT + #entries * ENTRY_HEIGHT
		local button = Button.new(Rect.new(self._left, top, WIDTH, BUTTON_HEIGHT), label, look.buttonColours)
		table.insert(entries, { id = id, button = button, detail = detail })
	end

	for _, id in ipairs(ids) do
		-- What it would do for this person, whether or not they have it
		local ability = self._taking and self:_find(worked, id) or self:_preview(id)
		local label = abilities[id].name
		-- Not while giving one up, when a mark would point at which to lose
		if not self._taking and Advice.suits(self._person, id) then
			label = label .. " (suggested)"
		end
		add(label, id, AbilityText.effect(ability) .. ". " .. AbilityText.cost(ability))
	end
	add(self._taking and "Cancel" or "Decline")

	return entries
end

---@param self AbilityOffer
---@param worked CharacterAbility[]
---@param id AbilityId
---@return CharacterAbility
function AbilityOffer:_find(worked, id)
	for _, ability in ipairs(worked) do
		if ability.id == id then
			return ability
		end
	end

	error("no such ability: " .. id)
end

---@param self AbilityOffer
---@param id AbilityId
---@return CharacterAbility
function AbilityOffer:_preview(id)
	local person = self._person
	local withIt = { stats = person.stats, abilities = { id } }
	return Profile.derive(withIt --[[@as Person]]).abilities[1]
end

--- Acts on a press, if it was on one of the buttons
---@param self AbilityOffer
---@param x number
---@param y number
---@return boolean pressed
function AbilityOffer:press(x, y)
	for _, entry in ipairs(self:_entries()) do
		if entry.button:contains(x, y) then
			self:_choose(entry.id)
			return true
		end
	end

	return false
end

---@param self AbilityOffer
---@param id AbilityId? Nil for the way out
function AbilityOffer:_choose(id)
	local person, taking = self._person, self._taking
	self._taking = nil
	if not id then
		if not taking then
			Growth.decline(person)
			Log.info("Declined an ability", { id = person.id })
		end
	elseif taking then
		Growth.take(person, taking, id)
		Log.info("Took an ability", { id = person.id, ability = taking, replaced = id })
	elseif Growth.isFull(person) then
		self._taking = id
	else
		Growth.take(person, id)
		Log.info("Took an ability", { id = person.id, ability = id })
	end
end

---@param self AbilityOffer
---@param mouseX number
---@param mouseY number
function AbilityOffer:draw(mouseX, mouseY)
	local entries = self:_entries()
	if #entries == 0 then
		return
	end

	love.graphics.setColor(look.highlightColour)
	local title = self._taking and "Give up which for " .. abilities[self._taking].name .. "?" or "New ability: choose one"
	love.graphics.print(title, self._left, self._top)

	for index, entry in ipairs(entries) do
		entry.button:draw(entry.button:contains(mouseX, mouseY))
		if entry.detail then
			local top = self._top + TITLE_HEIGHT + (index - 1) * ENTRY_HEIGHT + BUTTON_HEIGHT
			love.graphics.setColor(look.textColour)
			love.graphics.print(entry.detail, self._left, top + 4)
		end
	end
end

return AbilityOffer
