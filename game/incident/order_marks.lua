local look = require("game.config.look")

--- Draws in the world where the heroes are headed: each one's path, and the orders of those selected
local OrderMarks = {}

local PATH_END_RADIUS = 4
--- A line needs two points, each an x and a y
local MIN_LINE_COORDINATES = 4
local PATH_ALPHA = 0.5
local MARK_RADIUS = 10
--- The colour of each kind of order's mark
---@type table<OrderKind, Colour>
local MARK_COLOURS = {
	move = look.highlightColour,
	attack = { 0.9, 0.25, 0.2 },
	save = { 0.3, 0.9, 0.3 },
	treat = { 0.4, 0.8, 1 },
}

---@param view IncidentView
---@param hero Unit
local function drawPath(view, hero)
	local points = { view:toWorld(hero:getPosition()) }
	for _, tile in ipairs(hero:getPath()) do
		local x, y = view:toWorld(tile)
		table.insert(points, x)
		table.insert(points, y)
	end

	if #points >= MIN_LINE_COORDINATES then
		local red, green, blue = unpack(look.highlightColour)
		love.graphics.setColor(red, green, blue, PATH_ALPHA)
		love.graphics.line(points)
		love.graphics.circle("fill", points[#points - 1], points[#points], PATH_END_RADIUS)
	end
end

--- Where an order takes a hero, which for a villain out of sight is not given away
---@param incident Incident
---@param order Order
---@return Vec2?
function OrderMarks.placeOf(incident, order)
	if order.kind == "move" then
		return order.tile
	elseif order.kind == "attack" then
		return incident:isShown(order.target) and order.target:getPosition() or nil
	end

	return (order.civilian or order.friend):getPosition()
end

--- A line through the places of a hero's orders in turn, with a mark on each
---@param view IncidentView
---@param incident Incident
---@param hero Unit
local function drawOrders(view, incident, hero)
	local points, marks = {}, {}
	for index, order in ipairs(hero:getInstructions():getAll()) do
		local place = OrderMarks.placeOf(incident, order)
		if place then
			local x, y = view:toWorld(place)
			-- A move under way has its path drawn already, so the line goes on from where that ends
			if index == 1 and order.kind ~= "move" then
				local heroX, heroY = view:toWorld(hero:getPosition())
				table.insert(points, heroX)
				table.insert(points, heroY)
			end
			table.insert(points, x)
			table.insert(points, y)
			table.insert(marks, { x = x, y = y, colour = MARK_COLOURS[order.kind] })
		end
	end

	if #points >= MIN_LINE_COORDINATES then
		local red, green, blue = unpack(look.highlightColour)
		love.graphics.setColor(red, green, blue, PATH_ALPHA)
		love.graphics.line(points)
	end
	for _, mark in ipairs(marks) do
		love.graphics.setColor(mark.colour)
		love.graphics.circle("line", mark.x, mark.y, MARK_RADIUS)
		love.graphics.circle("fill", mark.x, mark.y, PATH_END_RADIUS)
	end
end

--- Goes under the units
---@param view IncidentView
---@param incident Incident
function OrderMarks.drawPaths(view, incident)
	for _, hero in ipairs(incident:getHeroes()) do
		if hero:isAlive() then
			drawPath(view, hero)
		end
	end
end

--- Goes over the units, as a mark may be on one
---@param view IncidentView
---@param incident Incident
function OrderMarks.drawOrders(view, incident)
	for _, hero in ipairs(incident:getSelected()) do
		if hero:isAlive() then
			drawOrders(view, incident, hero)
		end
	end
end

return OrderMarks
