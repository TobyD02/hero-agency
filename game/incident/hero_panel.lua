local CooldownSweep = require("game.incident.cooldown_sweep")
local look = require("game.config.look")
local Loadout = require("game.incident.loadout")
local AbilityText = require("game.people.ability_text")
local HeroSheet = require("game.incident.hero_sheet")
local HeroStatus = require("game.incident.hero_status")
local Rect = require("core.math.rect")
local Vec2 = require("core.math.vec2")

--- One hero's panel, in UI coordinates: a portrait with their name and role below, bars for health,
--- Stamina and Focus, a button for Auto, a mark for the leader of their group, and their abilities,
--- those in use lit. Where the panels go is `HeroColumn`'s.
local HeroPanel = {
	WIDTH = 330,
	HEIGHT = 102,
}

---@class HeroPanelLayout
---@field bounds Rect
---@field portrait Rect
---@field name Rect
---@field leader Rect
---@field health Rect
---@field stamina Rect
---@field focus Rect
---@field mode Rect
---@field cover Rect
---@field auto Rect
---@field abilities { ability: CharacterAbility, bounds: Rect }[]

---@class HeroPanelHit
---@field hero Unit
---@field ability CharacterAbility? Set if the point is on an ability, and not elsewhere on the panel
---@field auto boolean? Set if it is on the Auto button
---@field leader boolean? Set if it is on the leader mark

--- "chosen" by the player, leading by "role", or neither
---@alias LeaderMark "chosen"|"role"|"none"

--- What a panel shows
---@class HeroPanelState
---@field hero Unit
---@field member SquadMember The one the hero is playing
---@field portrait Sprite Drawn centred on the portrait
---@field selected boolean
---@field response ("flee"|"fight")?
---@field mark LeaderMark
---@field leading boolean Whether they lead their group now

local WIDTH, HEIGHT = HeroPanel.WIDTH, HeroPanel.HEIGHT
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
--- Under what they are doing: that they have no Focus to heal, or else whether they are sneaking, and
--- have been noticed
local COVER_TOP = MODE_TOP + MODE_HEIGHT
--- The Auto button, to the right of those words
local AUTO_WIDTH = 58
local AUTO_HEIGHT = 20
local AUTO_TOP = MODE_TOP + 3
--- At the right of the name
local LEADER_WIDTH = 58
local LEADER_HEIGHT = 16
local LEADER_TOP = PADDING + PORTRAIT_SIZE + 1
local LEADER_IDLE_COLOUR = { 0.45, 0.45, 0.45 }
local LEADER_CHOSEN_TEXT = { 0.1, 0.1, 0.12 }
local HIDDEN_COLOUR = { 0.55, 0.75, 1 }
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

--- Where everything in a panel goes
---@param left number
---@param top number
---@param abilities CharacterAbility[] The ones to show
---@return HeroPanelLayout
function HeroPanel.arrange(left, top, abilities)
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
		name = Rect.new(left + PADDING, top + PADDING + PORTRAIT_SIZE + BAR_GAP, rowWidth - LEADER_WIDTH - PADDING, NAME_HEIGHT),
		leader = Rect.new(left + WIDTH - PADDING - LEADER_WIDTH, top + LEADER_TOP, LEADER_WIDTH, LEADER_HEIGHT),
		health = Rect.new(barLeft, top + PADDING, barWidth, HEALTH_HEIGHT),
		stamina = Rect.new(barLeft, top + PADDING + HEALTH_HEIGHT + BAR_GAP, barWidth, RESOURCE_HEIGHT),
		focus = Rect.new(barLeft, top + PADDING + HEALTH_HEIGHT + RESOURCE_HEIGHT + BAR_GAP * 2, barWidth, RESOURCE_HEIGHT),
		mode = Rect.new(barLeft, top + MODE_TOP, barWidth - AUTO_WIDTH - PADDING, MODE_HEIGHT),
		cover = Rect.new(barLeft, top + COVER_TOP, barWidth - AUTO_WIDTH - PADDING, MODE_HEIGHT),
		auto = Rect.new(left + WIDTH - PADDING - AUTO_WIDTH, top + AUTO_TOP, AUTO_WIDTH, AUTO_HEIGHT),
		abilities = entries,
	}
end

--- What on a panel a point on it is over
---@param layout HeroPanelLayout
---@param hero Unit Whose panel it is
---@param x number
---@param y number
---@return HeroPanelHit
function HeroPanel.hit(layout, hero, x, y)
	if layout.auto:contains(x, y) then
		return { hero = hero, auto = true }
	end
	if layout.leader:contains(x, y) then
		return { hero = hero, leader = true }
	end
	for _, entry in ipairs(layout.abilities) do
		if entry.bounds:contains(x, y) then
			return { hero = hero, ability = entry.ability }
		end
	end

	return { hero = hero }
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

--- Lit while on, and in the colour of a warning while off, as the hero then waits to be told
---@param bounds Rect
---@param auto boolean
---@param hovered boolean
local function drawAuto(bounds, auto, hovered)
	local x, y, width, height = bounds:getValues()
	love.graphics.setColor(hovered and ICON_HOVER_FILL or ICON_FILL)
	love.graphics.rectangle("fill", x, y, width, height)
	love.graphics.setColor(auto and look.buttonColours.line or look.dangerColour)
	love.graphics.rectangle("line", x, y, width, height)
	local textTop = y + (height - love.graphics.getFont():getHeight()) / 2
	love.graphics.printf(auto and "Auto on" or "Auto off", x, textTop, width, "center")
end

--- Filled where the player chose them, outlined where they lead by role, and dim otherwise
---@param bounds Rect
---@param mark LeaderMark
---@param hovered boolean
local function drawLeader(bounds, mark, hovered)
	local x, y, width, height = bounds:getValues()
	local fill = hovered and ICON_HOVER_FILL or ICON_FILL
	love.graphics.setColor(mark == "chosen" and look.highlightColour or fill)
	love.graphics.rectangle("fill", x, y, width, height)
	local line = mark == "none" and LEADER_IDLE_COLOUR or look.highlightColour
	love.graphics.setColor(line)
	love.graphics.rectangle("line", x, y, width, height)
	love.graphics.setColor(mark == "chosen" and LEADER_CHOSEN_TEXT or line)
	local textTop = y + (height - love.graphics.getFont():getHeight()) / 2
	love.graphics.printf(mark == "none" and "Lead" or "Leader", x, textTop, width, "center")
end

--- What a tooltip says about the leader mark
---@param mark LeaderMark
---@param leading boolean Whether they lead their group now
---@return string
function HeroPanel.describeLeader(mark, leading)
	if mark == "role" then
		return "Leads the group by role. Click to choose them."
	end
	if mark == "none" then
		return "Click to choose them to lead the group."
	end

	local chosen = "Chosen to lead the group. Click to go back to choosing by role."
	if leading then
		return chosen
	end
	return chosen .. "\nIt goes by role while they are not exploring by themselves."
end

---@param layout HeroPanelLayout
---@param state HeroPanelState
---@param mouseX number
---@param mouseY number
---@return string? tooltip What to say about what the pointer is over
---@return boolean? sheet Whether that is the hero's whole sheet, which is wider
function HeroPanel.draw(layout, state, mouseX, mouseY)
	local hero = state.hero
	local tooltip, sheet
	local x, y, width, height = layout.bounds:getValues()
	love.graphics.setColor(PANEL_COLOUR)
	love.graphics.rectangle("fill", x, y, width, height)
	love.graphics.setColor(state.selected and look.highlightColour or look.buttonColours.line)
	love.graphics.rectangle("line", x, y, width, height)

	local px, py, pw, ph = layout.portrait:getValues()
	love.graphics.setColor(PORTRAIT_COLOUR)
	love.graphics.rectangle("fill", px, py, pw, ph)
	state.portrait:setPosition(Vec2.new(px + pw / 2, py + ph / 2))
	state.portrait:draw(not hero:isAlive() and DOWNED_TINT or nil)

	drawBar(layout.health, HEALTH_COLOUR, hero:getHealth() / hero:getMaxHealth(), HEALTH_LOST_COLOUR)
	local stamina, focus = hero:getEnergy():getPool("stamina"), hero:getEnergy():getPool("focus")
	drawBar(layout.stamina, STAMINA_COLOUR, stamina:get() / stamina:getMost(), STAMINA_SPENT_COLOUR)
	drawBar(layout.focus, FOCUS_COLOUR, focus:get() / focus:getMost(), FOCUS_SPENT_COLOUR)

	drawAuto(layout.auto, hero:isAuto(), layout.auto:contains(mouseX, mouseY))

	love.graphics.setColor(look.textColour)
	local modeX, modeY, modeWidth = layout.mode:getValues()
	love.graphics.printf(HeroStatus.describeMode(hero, state.response), modeX, modeY, modeWidth, "left")
	local cover, noticed = HeroStatus.describeCover(hero)
	local lack = HeroStatus.describeLack(hero)
	if lack then
		cover, noticed = lack, true
	end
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
			tooltip = HeroPanel.describeAbility(hero, entry.ability)
		end
	end

	local member = state.member
	local nameX, nameY, nameWidth = layout.name:getValues()
	love.graphics.setColor(look.textColour)
	love.graphics.printf(HeroSheet.title(member), nameX, nameY, nameWidth, "left")

	if layout.portrait:contains(mouseX, mouseY) or layout.name:contains(mouseX, mouseY) then
		tooltip, sheet = HeroSheet.describe(hero, member), true
	end

	local overLeader = layout.leader:contains(mouseX, mouseY)
	drawLeader(layout.leader, state.mark, overLeader)
	if overLeader then
		tooltip = HeroPanel.describeLeader(state.mark, state.leading)
	end

	return tooltip, sheet
end

return HeroPanel
