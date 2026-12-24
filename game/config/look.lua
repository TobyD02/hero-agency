--- Looks that more than one file shares

return {
	--- What the player can act on or has picked
	---@type Colour
	highlightColour = { 1, 0.85, 0.3 },
	---@type Colour
	dangerColour = { 0.85, 0.3, 0.3 },
	---@type Colour
	textColour = { 1, 1, 1 },
	fontSize = 12,

	--- Tells the sides apart, round the characters and on the minimap
	---@type table<MinimapMarkKind, Colour>
	sideColours = {
		hero = { 0.3, 0.9, 0.35 },
		civilian = { 1, 0.95, 0.2 },
		villain = { 0.95, 0.2, 0.2 },
	},

	---@type ButtonColours
	buttonColours = {
		fill = { 0.12, 0.12, 0.12 },
		hover = { 0.45, 0.38, 0.15 },
		line = { 1, 1, 1 },
		text = { 1, 1, 1 },
		disabled = { 0.45, 0.45, 0.45 },
	},

	characterSheet = { file = "Dungeon_Character_2.png", tileWidth = 16, tileHeight = 15, margin = 0, spacing = 1 },
}
