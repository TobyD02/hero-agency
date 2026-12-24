local Vec2 = require("core.math.vec2")

--- What a click on the world means, at a point given in tiles
local WorldClicks = {}

--- A left click selects the hero there, or orders those selected: to attack a villain, save a
--- civilian or walk there
---@param incident Incident
---@param x number
---@param y number
---@param add boolean? Whether it was a shift click, which changes the selection or queues the order
function WorldClicks.click(incident, x, y, add)
	local hero = incident:heroAt(x, y)
	if hero then
		if add then
			incident:toggleSelected(hero)
		else
			incident:select(hero)
		end
		return
	end

	local villain = incident:villainAt(x, y)
	local civilian = incident:civilianAt(x, y)
	if villain then
		incident:orderAttack(villain, add)
	elseif civilian then
		incident:orderSave(civilian, add)
	else
		incident:orderMove(Vec2.new(math.floor(x + 0.5), math.floor(y + 0.5)), add)
	end
end

--- A right click on a friend orders those selected to treat them
---@param incident Incident
---@param x number
---@param y number
---@param add boolean? Whether to queue the order
function WorldClicks.treat(incident, x, y, add)
	local friend = incident:friendAt(x, y)
	if friend then
		incident:orderTreat(friend, add)
	end
end

return WorldClicks
