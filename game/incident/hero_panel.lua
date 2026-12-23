local class = require("core.class")
local CooldownSweep = require("game.incident.cooldown_sweep")
local look = require("game.config.look")
local Loadout = require("game.incident.loadout")
local AbilityText = require("game.people.ability_text")
local HeroSheet = require("game.incident.hero_sheet")
local Rect = require("core.math.rect")
local Vec2 = require("core.math.vec2")

--- A panel for each hero down the right of the window, in UI coordinates: a portrait with their name
--- and role below, bars for
--- health, Stamina and Focus, and the hero's abilities, those in use lit. Clicking the portrait
--- selects the hero, hovering it or the name shows their whole sheet, and clicking an ability puts it in use.
---@class HeroPanel
---@field _left number
---@field _windowHeight number
local HeroPanel = class()

---@class HeroPanelLayout
---@field bounds Rect
---@field portrait Rect
---@field name Rect
---@field health Rect
---@field stamina Rect
---@field focus Rect
---@field mode Rect
---@field cover Rect
---@field abilities { ability: CharacterAbility, bounds: Rect }[]

---@class HeroPanelHit
---@field hero Unit
---@field ability CharacterAbility? Set if the point is on an ability, and not elsewhere on the panel

local WIDTH = 330
local HEIGHT = 102
local GAP = 6
local MARGIN = 8
local TOP = 8
local PADDING = 6
local PORTRAIT_SIZE = 48
local NAME_HEIGHT = 14
local BAR_LEFT = PADDING + PORTRAIT_SIZE + PADDING
local HEALTH_HEIGHT = 8
local RESOURCE_HEIGHT = 5
local BAR_GAP = 2
--- Icons shrink to fit when there are more than fit at this width
local ABILITY_WIDTH = 44
local ABILITY_HEIGHT = 22
local ABILITY_GAP = 3
--- Shown where an ability's name is cut short, as there is no art for icons yet
local ELLIPSIS = "..."
--- Space kept at the sides of an icon's label
local LABEL_MARGIN = 3
local MODE_TOP = 29
local MODE_HEIGHT = 14
--- Under what they are doing: whether they are sneaking, and have been noticed
local COVER_TOP = MODE_TOP + MODE_HEIGHT
local HIDDEN_COLOUR = { 0.55, 0.75, 1 }
--- What an action is called in a hero's panel. One with an ability is followed by its name.
---@type table<ActionId, string>
local DOING = { revive = "Reviving", heal = "Healing", support = "Taunting", block = "Blocking", attack = "Attacking", save = "Saving", explore = "Exploring" }
--- The order of the icons, so that those of a kind are together
---@type table<AbilityKind, integer>
local KIND_ORDER = { offensive = 1, defensive = 2, healing = 3, support = 4, buff = 5, sneak = 6 }
local ICON_FILL = { 0.14, 0.14, 0.16 }
local ICON_HOVER_FILL = { 0.22, 0.22, 0.25 }
local PORTRAIT_COLOUR = { 0.08, 0.08, 0.1 }
local PANEL_COLOUR = { 0.1, 0.1, 0.12 }
local HEALTH_LOST_COLOUR = { 0.6, 0.15, 0.15 }
local HEALTH_COLOUR = { 0.3, 0.75, 0.3 }
local STAMINA_SPENT_COLOUR = { 0.32, 0.24, 0.08 }
local STAMINA_COLOUR = { 0.92, 0.7, 0.25 }
local FOCUS_SPENT_COLOUR = { 0.12, 0.18, 0.32 }
local FOCUS_COLOUR = { 0.3, 0.6, 0.95 }
local DOWNED_TINT = { 0.35, 0.35, 0.35 }
local INACTIVE_TINT = 0.45
local TOOLTIP_PADDING = 6
local TOOLTIP_WIDTH = 190
local SHEET_WIDTH = 300
local TOOLTIP_COLOUR = { 0.05, 0.05, 0.07 }
local TOOLTIP_GAP = 8

---@param windowWidth number
---@param windowHeight number
---@return HeroPanel
function HeroPanel.new(windowWidth, windowHeight)
	return setmetatable({ _windowHeight = windowHeight, _left = windowWidth - WIDTH - MARGIN }, HeroPanel) --[[@as HeroPanel]]
end

--- A hero's abilities in the order of their icons: attacks, then guards, healing, support and sneaking
---@param abilities CharacterAbility[]
---@return CharacterAbility[]
function HeroPanel.shown(abilities)
	local shown = {}
	for kind = 1, 6 do
		for _, ability in ipairs(abilities) do
			if KIND_ORDER[ability.kind] == kind then
				table.insert(shown, ability)
			end
		end
	end

	return shown
end

--- What is written on an ability's icon: its first word, with "..." where anything is left out
---@param name string
---@param fits fun(text: string): boolean Whether the text fits on the icon
---@return string
function HeroPanel.iconLabel(name, fits)
	local word = name:match("^%S+") --[[@as string]]
	if word == name and fits(word) then
		return word
	end

	while #word > 0 and not fits(word .. ELLIPSIS) do
		word = word:sub(1, -2)
	end

	return word .. ELLIPSIS
end

--- What a hero is doing, written in their panel
---@param hero Unit
---@param response "flee"|"fight"? What they are doing about being attacked
---@return string
function HeroPanel.describeMode(hero, response)
	if not hero:isAlive() then
		return "Down"
	end
	if response then
		return response == "flee" and "Fleeing" or "Fighting back"
	end

	local doing = hero:getDoing()
	if not doing then
		return "Waiting"
	end
	local sought = hero:getChase():getSought()
	if doing == "attack" and sought then
		return "Looking for " .. sought:getName()
	end

	local active = hero:getLoadout():getAbility(doing)
	if not active then
		return DOING[doing]
	end

	local verb = active.kind == "buff" and "Buffing" or DOING[doing]
	local slot = (doing == "revive" or doing == "heal") and "heal" or doing --[[@as AbilitySlot]]
	local usable = hero:getEnergy():getUsable(slot)
	-- Out of Focus, another ability is doing the job
	if usable and usable ~= active then
		return verb .. ": " .. usable.name .. " (no Focus)"
	end
	return verb .. ": " .. active.name
end

--- What is said of a sneaking hero
---@param hero Unit
---@return string? text Nil unless they are sneaking
---@return boolean? noticed Whether an enemy has noticed them
function HeroPanel.describeCover(hero)
	if not hero:isAlive() or not hero:getAttributes():isSneaking() then
		return
	end

	local noticed = hero:getCover():isNoticed()
	return noticed and "Sneaking: noticed" or "Sneaking: hidden", noticed
end

--- Where everything in the panel goes
---@param self HeroPanel
---@param index integer Which panel, from the top
---@param abilities CharacterAbility[] The ones to show
---@return HeroPanelLayout
function HeroPanel:arrange(index, abilities)
	local left, top = self._left, TOP + (index - 1) * (HEIGHT + GAP)
	local barLeft, barWidth = left + BAR_LEFT, WIDTH - BAR_LEFT - PADDING
	local entries = {}
	local rowWidth = WIDTH - PADDING * 2
	local fitting = (rowWidth - (#abilities - 1) * ABILITY_GAP) / math.max(1, #abilities)
	local iconWidth = math.min(ABILITY_WIDTH, fitting)
	for column, ability in ipairs(abilities) do
		local x = left + PADDING + (column - 1) * (iconWidth + ABILITY_GAP)
		entries[column] = { ability = ability, bounds = Rect.new(x, top + HEIGHT - PADDING - ABILITY_HEIGHT, iconWidth, ABILITY_HEIGHT) }
	end

	return {
		bounds = Rect.new(left, top, WIDTH, HEIGHT),
		portrait = Rect.new(left + PADDING, top + PADDING, PORTRAIT_SIZE, PORTRAIT_SIZE),
		name = Rect.new(left + PADDING, top + PADDING + PORTRAIT_SIZE + BAR_GAP, rowWidth, NAME_HEIGHT),
		health = Rect.new(barLeft, top + PADDING, barWidth, HEALTH_HEIGHT),
		stamina = Rect.new(barLeft, top + PADDING + HEALTH_HEIGHT + BAR_GAP, barWidth, RESOURCE_HEIGHT),
		focus = Rect.new(barLeft, top + PADDING + HEALTH_HEIGHT + RESOURCE_HEIGHT + BAR_GAP * 2, barWidth, RESOURCE_HEIGHT),
		mode = Rect.new(barLeft, top + MODE_TOP, barWidth, MODE_HEIGHT),
		cover = Rect.new(barLeft, top + COVER_TOP, barWidth, MODE_HEIGHT),
		abilities = entries,
	}
end

---@param self HeroPanel
---@param hero Unit
---@param index integer
---@return HeroPanelLayout
function HeroPanel:_layoutOf(hero, index)
	return self:arrange(index, HeroPanel.shown(hero:getLoadout():getAll()))
end

--- Whether the point is on any panel
---@param self HeroPanel
---@param count integer
---@param x number
---@param y number
---@return boolean
function HeroPanel:covers(count, x, y)
	for index = 1, count do
		if Rect.new(self._left, TOP + (index - 1) * (HEIGHT + GAP), WIDTH, HEIGHT):contains(x, y) then
			return true
		end
	end

	return false
end

--- What on a panel the point is over, if anything
---@param self HeroPanel
---@param heroes Unit[]
---@param x number
---@param y number
---@return HeroPanelHit?
function HeroPanel:hitAt(heroes, x, y)
	for index, hero in ipairs(heroes) do
		local layout = self:_layoutOf(hero, index)
		if layout.bounds:contains(x, y) then
			for _, entry in ipairs(layout.abilities) do
				if entry.bounds:contains(x, y) then
					return { hero = hero, ability = entry.ability }
				end
			end
			return { hero = hero }
		end
	end
end

--- What a tooltip says about an ability, for the hero who has it
---@param hero Unit
---@param ability CharacterAbility
---@return string
function HeroPanel.describeAbility(hero, ability)
	local lines = {
		ability.name,
		AbilityText.effect(ability),
		AbilityText.cost(ability),
		AbilityText.cooldown(ability),
	}
	if ability.kind == "defensive" then
		local chance = math.min(1, hero:getAvoidChance())
		local guarded = Loadout.guardedChance(hero:getAvoidChance(), ability)
		table.insert(lines, string.format("Avoids %d%% of hits, %d%% unguarded", guarded * 100, chance * 100))
	end

	return table.concat(lines, "\n")
end

---@param rect Rect
---@param colour Colour
---@param fraction number
---@param spent Colour
local function drawBar(rect, colour, fraction, spent)
	local x, y, width, height = rect:getValues()
	love.graphics.setColor(spent)
	love.graphics.rectangle("fill", x, y, width, height)
	love.graphics.setColor(colour)
	love.graphics.rectangle("fill", x, y, width * math.max(0, math.min(1, fraction)), height)
end

---@param font love.Font
---@param width number
---@return fun(text: string): boolean fits Whether the text is no wider than that in the font
local function fitsWithin(font, width)
	---@param text string
	---@return boolean
	return function(text)
		return font:getWidth(text) <= width
	end
end

--- A box of text beside the panel, so it does not hide the one hovered, moved up if it would run off
--- the bottom of the window
---@param self HeroPanel
---@param text string
---@param width number Of the text
---@param panel Rect
function HeroPanel:_drawTooltip(text, width, panel)
	local font = love.graphics.getFont()
	local _, lines = font:getWrap(text, width)
	local height = #lines * font:getHeight() + TOOLTIP_PADDING * 2
	local boxWidth = width + TOOLTIP_PADDING * 2
	local left = self._left - boxWidth - TOOLTIP_GAP
	local _, panelTop = panel:getValues()
	local top = math.max(0, math.min(panelTop, self._windowHeight - height))
	love.graphics.setColor(TOOLTIP_COLOUR)
	love.graphics.rectangle("fill", left, top, boxWidth, height)
	love.graphics.setColor(look.buttonColours.line)
	love.graphics.rectangle("line", left, top, boxWidth, height)
	love.graphics.setColor(look.textColour)
	love.graphics.printf(text, left + TOOLTIP_PADDING, top + TOOLTIP_PADDING, width, "left")
end

---@param self HeroPanel
---@param heroes Unit[]
---@param members SquadMember[] The one each hero is playing, in the same order
---@param selected table<Unit, boolean>
---@param portraits table<Unit, Sprite> Drawn centred on the portrait
---@param mouseX number
---@param mouseY number
---@param responses table<Unit, "flee"|"fight">
function HeroPanel:draw(heroes, members, selected, portraits, mouseX, mouseY, responses)
	local tooltip, tooltipPanel, tooltipWidth
	for index, hero in ipairs(heroes) do
		local layout = self:_layoutOf(hero, index)
		local x, y, width, height = layout.bounds:getValues()
		love.graphics.setColor(PANEL_COLOUR)
		love.graphics.rectangle("fill", x, y, width, height)
		love.graphics.setColor(selected[hero] and look.highlightColour or look.buttonColours.line)
		love.graphics.rectangle("line", x, y, width, height)

		local px, py, pw, ph = layout.portrait:getValues()
		love.graphics.setColor(PORTRAIT_COLOUR)
		love.graphics.rectangle("fill", px, py, pw, ph)
		portraits[hero]:setPosition(Vec2.new(px + pw / 2, py + ph / 2))
		portraits[hero]:draw(not hero:isAlive() and DOWNED_TINT or nil)

		drawBar(layout.health, HEALTH_COLOUR, hero:getHealth() / hero:getMaxHealth(), HEALTH_LOST_COLOUR)
		local stamina, focus = hero:getEnergy():getPool("stamina"), hero:getEnergy():getPool("focus")
		drawBar(layout.stamina, STAMINA_COLOUR, stamina:get() / stamina:getMost(), STAMINA_SPENT_COLOUR)
		drawBar(layout.focus, FOCUS_COLOUR, focus:get() / focus:getMost(), FOCUS_SPENT_COLOUR)

		love.graphics.setColor(look.textColour)
		local modeX, modeY, modeWidth = layout.mode:getValues()
		love.graphics.printf(HeroPanel.describeMode(hero, responses[hero]), modeX, modeY, modeWidth, "left")
		local cover, noticed = HeroPanel.describeCover(hero)
		if cover then
			local coverX, coverY, coverWidth = layout.cover:getValues()
			love.graphics.setColor(noticed and look.dangerColour or HIDDEN_COLOUR)
			love.graphics.printf(cover, coverX, coverY, coverWidth, "left")
		end

		for _, entry in ipairs(layout.abilities) do
			local hovered = entry.bounds:contains(mouseX, mouseY)
			local bx, by, bw, bh = entry.bounds:getValues()
			local loadout = hero:getLoadout()
			local lit = entry.ability == loadout:getActive("attack")
				or entry.ability == loadout:getActive("block")
				or entry.ability == loadout:getActive("heal")
				or entry.ability == loadout:getActive("support")
				or entry.ability == loadout:getActive("sneak")
			love.graphics.setColor(hovered and ICON_HOVER_FILL or ICON_FILL)
			love.graphics.rectangle("fill", bx, by, bw, bh)
			local tint = lit and 1 or INACTIVE_TINT
			love.graphics.setColor(tint, tint, tint)
			love.graphics.rectangle("line", bx, by, bw, bh)
			local textHeight = love.graphics.getFont():getHeight()
			local font = love.graphics.getFont()
			local label = HeroPanel.iconLabel(entry.ability.name, fitsWithin(font, bw - LABEL_MARGIN * 2))
			love.graphics.printf(label, bx, by + (bh - textHeight) / 2, bw, "center")
			local cooling = hero:getEnergy():getCooldowns():getShare(entry.ability.id)
			if cooling > 0 then
				CooldownSweep.draw(entry.bounds, cooling)
			end
			if hovered then
				tooltip, tooltipPanel, tooltipWidth = HeroPanel.describeAbility(hero, entry.ability), layout.bounds, TOOLTIP_WIDTH
			end
		end

		local member = members[index] --[[@as SquadMember]]
		local nameX, nameY, nameWidth = layout.name:getValues()
		love.graphics.setColor(look.textColour)
		love.graphics.printf(HeroSheet.title(member), nameX, nameY, nameWidth, "left")

		if layout.portrait:contains(mouseX, mouseY) or layout.name:contains(mouseX, mouseY) then
			tooltip, tooltipPanel, tooltipWidth = HeroSheet.describe(hero, member), layout.bounds, SHEET_WIDTH
		end
	end

	if tooltip then
		self:_drawTooltip(tooltip, tooltipWidth, tooltipPanel)
	end
end

return HeroPanel
