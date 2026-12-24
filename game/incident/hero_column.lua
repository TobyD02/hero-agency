local class = require("core.class")
local HeroPanel = require("game.incident.hero_panel")
local Rect = require("core.math.rect")

--- Where the hero panels go down the right of the window, in UI coordinates: listed by group, each
--- group under its number and apart from the next
---@class HeroColumn
---@field _blocks GroupBlock[]
---@field _bounds Rect From the top of the first block to the bottom of the last
local HeroColumn = class()

---@class PanelPlace
---@field hero Unit
---@field layout HeroPanelLayout

--- One group's part of the column
---@class GroupBlock
---@field number integer
---@field bounds Rect The heading and the panels under it
---@field heading Rect
---@field panels PanelPlace[]

local MARGIN = 8
local TOP = 8
--- Between the panels of a group
local GAP = 6
--- Over each group, for its number
local HEADING_HEIGHT = 14
local HEADING_WIDTH = 64
--- Between one group and the next's heading. Four groups of one still end above the Centre button in
--- the smallest window.
local GROUP_GAP = 4

---@param windowWidth number
---@param groups Group[] In the order to list them
---@return HeroColumn
function HeroColumn.new(windowWidth, groups)
	local left = windowWidth - HeroPanel.WIDTH - MARGIN
	local blocks, top = {}, TOP
	for index, group in ipairs(groups) do
		local panels, panelTop = {}, top + HEADING_HEIGHT
		for member, hero in ipairs(group.members) do
			local shown = HeroPanel.shown(hero:getLoadout():getAll())
			panels[member] = { hero = hero, layout = HeroPanel.arrange(left, panelTop, shown) }
			panelTop = panelTop + HeroPanel.HEIGHT + GAP
		end

		local height = panelTop - GAP - top
		blocks[index] = {
			number = group.number,
			bounds = Rect.new(left, top, HeroPanel.WIDTH, height),
			heading = Rect.new(left, top, HEADING_WIDTH, HEADING_HEIGHT),
			panels = panels,
		}
		top = top + height + GROUP_GAP
	end

	local bounds = Rect.new(left, TOP, HeroPanel.WIDTH, math.max(0, top - GROUP_GAP - TOP))
	return setmetatable({ _blocks = blocks, _bounds = bounds }, HeroColumn) --[[@as HeroColumn]]
end

---@param self HeroColumn
---@return GroupBlock[]
function HeroColumn:getBlocks()
	return self._blocks
end

---@param self HeroColumn
---@param hero Unit
---@return HeroPanelLayout?
function HeroColumn:layoutOf(hero)
	for _, block in ipairs(self._blocks) do
		for _, panel in ipairs(block.panels) do
			if panel.hero == hero then
				return panel.layout
			end
		end
	end
end

--- Whether the point is on a panel or a group's heading
---@param self HeroColumn
---@param x number
---@param y number
---@return boolean
function HeroColumn:covers(x, y)
	for _, block in ipairs(self._blocks) do
		if block.heading:contains(x, y) then
			return true
		end
		for _, panel in ipairs(block.panels) do
			if panel.layout.bounds:contains(x, y) then
				return true
			end
		end
	end

	return false
end

--- Whether the point is anywhere from the top of the column to its bottom, between panels included
---@param self HeroColumn
---@param x number
---@param y number
---@return boolean
function HeroColumn:spans(x, y)
	return self._bounds:contains(x, y)
end

--- The group whose part of the column the point is in
---@param self HeroColumn
---@param x number
---@param y number
---@return GroupBlock?
function HeroColumn:blockAt(x, y)
	for _, block in ipairs(self._blocks) do
		if block.bounds:contains(x, y) then
			return block
		end
	end
end

--- What on a panel the point is over, if anything
---@param self HeroColumn
---@param x number
---@param y number
---@return HeroPanelHit?
function HeroColumn:hitAt(x, y)
	for _, block in ipairs(self._blocks) do
		for _, panel in ipairs(block.panels) do
			if panel.layout.bounds:contains(x, y) then
				return HeroPanel.hit(panel.layout, panel.hero, x, y)
			end
		end
	end
end

--- The hero whose portrait is at the point
---@param self HeroColumn
---@param x number
---@param y number
---@return Unit?
function HeroColumn:portraitAt(x, y)
	for _, block in ipairs(self._blocks) do
		for _, panel in ipairs(block.panels) do
			if panel.layout.portrait:contains(x, y) then
				return panel.hero
			end
		end
	end
end

return HeroColumn
