local class = require("core.class")
local look = require("game.config.look")
local Button = require("core.ui.button")
local Rect = require("core.math.rect")

--- A hero's abilities above the priority bar, in UI coordinates: a row for fighting and one under
--- it for support. Clicking one puts it in use.
---@class AbilityBar
---@field _centre number
---@field _bottom number The bottom of the lower row
local AbilityBar = class()

---@class AbilityButton
---@field ability CharacterAbility
---@field bounds Rect

--- Top row first
---@type { slot: AbilitySlot, label: string, kinds: table<AbilityKind, boolean> }[]
local ROWS = {
	{ slot = "fight", label = "Fight", kinds = { offensive = true, defensive = true } },
	{ slot = "support", label = "Support", kinds = { support = true } },
}
local WIDTH = 96
local HEIGHT = 28
local ROW_GAP = 4
--- From the window's bottom edge, clear of the priority bar
local BOTTOM_GAP = 64
--- Between a row and what is written before it
local LABEL_GAP = 8
local LABEL_WIDTH = 60

---@param windowWidth number
---@param windowHeight number
---@return AbilityBar
function AbilityBar.new(windowWidth, windowHeight)
	local self = setmetatable({ _centre = windowWidth / 2, _bottom = windowHeight - BOTTOM_GAP }, AbilityBar)
	return self --[[@as AbilityBar]]
end

--- Where each ability's button goes, a row at a time
---@param self AbilityBar
---@param abilities CharacterAbility[]
---@return AbilityButton[][] rows In the order of ROWS
function AbilityBar:arrange(abilities)
	local rows = {}
	for index, row in ipairs(ROWS) do
		local shown = {}
		for _, ability in ipairs(abilities) do
			if row.kinds[ability.kind] then
				table.insert(shown, ability)
			end
		end

		local left = self._centre - #shown * WIDTH / 2
		local top = self._bottom - (#ROWS - index + 1) * HEIGHT - (#ROWS - index) * ROW_GAP
		rows[index] = {}
		for column, ability in ipairs(shown) do
			rows[index][column] = { ability = ability, bounds = Rect.new(left + (column - 1) * WIDTH, top, WIDTH, HEIGHT) }
		end
	end

	return rows
end

---@param self AbilityBar
---@param abilities CharacterAbility[]
---@param x number
---@param y number
---@return AbilityId? id The one whose button covers the point
function AbilityBar:abilityAt(abilities, x, y)
	for _, row in ipairs(self:arrange(abilities)) do
		for _, entry in ipairs(row) do
			if entry.bounds:contains(x, y) then
				return entry.ability.id
			end
		end
	end
end

--- Highlights the abilities in use
---@param self AbilityBar
---@param loadout Loadout
---@param mouseX number
---@param mouseY number
function AbilityBar:draw(loadout, mouseX, mouseY)
	for index, row in ipairs(self:arrange(loadout:getAll())) do
		local first = row[1]
		if first then
			local x, y, _, height = first.bounds:getValues()
			local textHeight = love.graphics.getFont():getHeight()
			love.graphics.setColor(look.textColour)
			local left = x - LABEL_WIDTH - LABEL_GAP
			love.graphics.printf(ROWS[index].label, left, y + (height - textHeight) / 2, LABEL_WIDTH, "right")
		end

		for _, entry in ipairs(row) do
			local button = Button.new(entry.bounds, entry.ability.name, look.buttonColours)
			local active = loadout:getActive(ROWS[index].slot) == entry.ability
			button:draw(active or button:contains(mouseX, mouseY))
		end
	end
end

return AbilityBar
