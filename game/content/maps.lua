--- The maps of what the agency watches, by its size (`docs/DESIGN.md`, Headquarters and size). Each
--- after the first says where the one before it lies inside it.

--- A kind of thing on a map and where it is. What it looks like is up to what draws it.
---@class MapLayer
---@field kind string
---@field areas number[][]? Filled shapes, each a flat list of x then y
---@field paths number[][]? Lines, likewise
---@field spots { x: number, y: number, size: number }[]?
---@field land boolean? Set to take the map's land as its areas

--- Positions are in the map's own units. Land is polygons, with water between them, and is where
--- calls can be.
---@class AreaMap
---@field name string
---@field width number
---@field height number
---@field land Point[][]
---@field previous { x: number, y: number, width: number, height: number }? Where the size below lies
---@field layers MapLayer[] Drawn in order, over the land

---@type AreaMap[]
return {
	require("game.content.maps.neighbourhood"),
	require("game.content.maps.district"),
	require("game.content.maps.city"),
	require("game.content.maps.region"),
	require("game.content.maps.country"),
}
