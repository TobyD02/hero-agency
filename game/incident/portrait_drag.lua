--- What letting go of a portrait being dragged would do
local PortraitDrag = {}

--- Onto a group's part of the column, the hero joins it. Clear of the column they get a group of
--- their own, unless they have one already.
---@param column HeroColumn
---@param groups Groups
---@param hero Unit Whose portrait it is
---@param x number Where it is let go, in UI coordinates
---@param y number
---@return integer? number The group they would move to, nil if they would stay
function PortraitDrag.into(column, groups, hero, x, y)
	local from = groups:numberOf(hero)
	local block = column:blockAt(x, y)
	if block then
		return block.number ~= from and block.number or nil
	end
	-- Just missing a group, in the gap between two, is not asking for a new one
	if column:spans(x, y) or #groups:membersOf(hero) == 1 then
		return
	end

	return groups:getFreeNumber()
end

return PortraitDrag
