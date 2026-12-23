local look = require("game.config.look")

--- Draws in the world where the heroes are headed
local OrderMarks = {}

local PATH_END_RADIUS = 4
--- A line needs two points, each an x and a y
local MIN_LINE_COORDINATES = 4
local PATH_ALPHA = 0.5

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

---@param view IncidentView
---@param incident Incident
function OrderMarks.drawPaths(view, incident)
	for _, hero in ipairs(incident:getHeroes()) do
		if hero:isAlive() then
			drawPath(view, hero)
		end
	end
end

return OrderMarks
