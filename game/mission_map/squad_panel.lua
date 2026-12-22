local Constants = require("constants")
local look = require("game.config.look")
local Vec2 = require("core.math.vec2")
local Sprite = require("core.nodes.sprite")
local SpriteSheet = require("core.graphics.sprite_sheet")
local class = require("core.class")
local abilities = require("game.content.abilities")
local config = require("game.config.people")
local Loadout = require("game.incident.loadout")
local statList = require("game.people.stats")

--- Who is in the squad, with their health, Focus and stats, in UI coordinates
---@class SquadPanel
---@field _squad Squad
---@field _sprites Sprite[] In the order of the squad
local SquadPanel = class()

local MARGIN = 24
local SPRITE_SCALE = 2
--- From the sprite's middle to the text beside it
local TEXT_GAP = 24
local LINE_HEIGHT = 16
local MEMBER_GAP = 12
--- Few enough to keep the panel clear of the map in the smallest window
local STATS_PER_LINE = 3
local ABILITIES_PER_LINE = 2

---@param chance number From 0 to 1
---@return string
local function percent(chance)
	return math.floor(chance * 100 + 0.5) .. "%"
end

--- The lines written about a member
---@param member SquadMember
---@return string[]
function SquadPanel.describe(member)
	local person = member.profile.person
	local health = member.health > 0 and math.ceil(member.health) .. " / " .. member.profile.health or "Down"
	local focus = math.floor(member.focus) .. " / " .. math.floor(member.profile.focus)
	-- On one line, so that a full squad still fits the smallest window
	local lines = { person.firstName .. " " .. person.lastName, "Health: " .. health .. "   Focus: " .. focus }

	for first = 1, #statList, STATS_PER_LINE do
		local parts = {}
		for index = first, math.min(first + STATS_PER_LINE - 1, #statList) do
			local stat = statList[index]
			table.insert(parts, stat.short .. " " .. person.stats[stat.name])
		end
		table.insert(lines, table.concat(parts, "   "))
	end

	local profile = member.profile
	local avoid = "Avoid hits: " .. percent(profile.avoidChance)
	local guard = Loadout.strongest(profile.abilities, "defensive")
	if guard then
		avoid = avoid .. ", guarding " .. percent(Loadout.guardedChance(profile.avoidChance, guard))
	end
	table.insert(lines, avoid)

	-- Everyone has the basic abilities, so only the others tell heroes apart
	local basic = {}
	for _, id in ipairs(config.basicAbilities) do
		basic[id] = true
	end
	local names = {}
	for _, id in ipairs(person.abilities) do
		if not basic[id] then
			table.insert(names, abilities[id].name)
		end
	end
	for first = 1, #names, ABILITIES_PER_LINE do
		local text = table.concat(names, ", ", first, math.min(first + ABILITIES_PER_LINE - 1, #names))
		table.insert(lines, (first == 1 and "Abilities: " or "   ") .. text)
	end

	return lines
end

---@param squad Squad
---@return SquadPanel
function SquadPanel.new(squad)
	local sheet = look.characterSheet
	local spriteSheet = SpriteSheet.new(Constants.ASSETS_PATH .. sheet.file, sheet.tileWidth, sheet.tileHeight, sheet.margin, sheet.spacing)
	local sprites = {}
	for index, member in ipairs(squad:getMembers()) do
		sprites[index] = Sprite.new(spriteSheet:getRegion(member.profile.person.look))
		sprites[index]:setScale(Vec2.ONE * SPRITE_SCALE)
	end

	return setmetatable({ _squad = squad, _sprites = sprites }, SquadPanel) --[[@as SquadPanel]]
end

---@param self SquadPanel
function SquadPanel:draw()
	local top = MARGIN
	for index, member in ipairs(self._squad:getMembers()) do
		local lines = SquadPanel.describe(member)

		love.graphics.setColor(look.textColour)
		self._sprites[index]:setPosition(Vec2.new(MARGIN, top + LINE_HEIGHT))
		self._sprites[index]:draw()
		for line, text in ipairs(lines) do
			love.graphics.print(text, MARGIN + TEXT_GAP, top + (line - 1) * LINE_HEIGHT)
		end

		top = top + #lines * LINE_HEIGHT + MEMBER_GAP
	end
end

return SquadPanel
