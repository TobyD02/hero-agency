--- The area an agency starts out watching. Positions are in the map's own units; the land is
--- polygons, with water between them.
---@class AreaMap
---@field name string
---@field width number
---@field height number
---@field land Point[][]

---@type AreaMap
return {
	name = "The Neighbourhood",
	width = 800,
	height = 600,
	land = {
		-- The main shore
		{
			{ x = 40, y = 60 },
			{ x = 330, y = 30 },
			{ x = 470, y = 90 },
			{ x = 500, y = 250 },
			{ x = 420, y = 360 },
			{ x = 450, y = 520 },
			{ x = 260, y = 570 },
			{ x = 60, y = 480 },
			{ x = 20, y = 260 },
		},
		-- Across the river
		{
			{ x = 560, y = 70 },
			{ x = 760, y = 100 },
			{ x = 780, y = 320 },
			{ x = 700, y = 560 },
			{ x = 560, y = 540 },
			{ x = 530, y = 330 },
		},
	},
}
