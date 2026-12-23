--- The words that belong to something in the world, drawn in UI coordinates over where it is: the
--- names under heroes and villains, and what floats up from them
local WorldWords = {}

local LABEL_WIDTH = 128
local FLOATING_WIDTH = 80
--- How far above a character's middle words start, in the world, to clear their health bar
local FLOATING_RAISE = 36
local SHADOW_COLOUR = { 0, 0, 0 }

---@param view IncidentView
---@param camera Camera
---@param ui UiLayer
---@param effects HitEffects
function WorldWords.draw(view, camera, ui, effects)
	-- Zoomed out, those on neighbouring tiles are too close for their names to be read
	local labels = camera:getScale() >= 1 and view:getLabels() or {}
	for _, label in ipairs(labels) do
		local x, y = ui:fromScreen(camera:toScreen(label.x, label.y))
		love.graphics.setColor(label.colour)
		love.graphics.printf(label.text, x - LABEL_WIDTH / 2, y, LABEL_WIDTH, "center")
	end

	for _, floating in ipairs(effects:getFloating()) do
		local worldX, worldY = view:toWorld(floating.position)
		local x, y = ui:fromScreen(camera:toScreen(worldX, worldY - FLOATING_RAISE))
		local left, top = x - FLOATING_WIDTH / 2, y - floating.rise
		-- A shadow keeps it readable over the floor and sprites
		love.graphics.setColor(SHADOW_COLOUR)
		love.graphics.printf(floating.text, left + 1, top + 1, FLOATING_WIDTH, "center")
		love.graphics.setColor(floating.colour)
		love.graphics.printf(floating.text, left, top, FLOATING_WIDTH, "center")
	end
end

return WorldWords
