local Constants = require("constants")
local look = require("game.config.look")
local Vec2 = require("core.math.vec2")
local Sprite = require("core.nodes.sprite")
local SpriteSheet = require("core.graphics.sprite_sheet")
local class = require("core.class")
local statList = require("game.people.stats")

--- Who is in the squad, with their health and stats, in UI coordinates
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

--- The lines written about a member
---@param member SquadMember
---@return string[]
function SquadPanel.describe(member)
	local person = member.profile.person
	local health = member.health > 0 and math.ceil(member.health) .. " / " .. member.profile.health or "Down"
	local lines = { person.firstName .. " " .. person.lastName, "Health: " .. health }

	for first = 1, #statList, STATS_PER_LINE do
		local parts = {}
		for index = first, math.min(first + STATS_PER_LINE - 1, #statList) do
			local stat = statList[index]
			table.insert(parts, stat.short .. " " .. person.stats[stat.name])
		end
		table.insert(lines, table.concat(parts, "   "))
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
