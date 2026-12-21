--- A hand-written part of a layout, covering one or more cells of a grid. A doorway is floor in the
--- middle of a cell's outer edge, so that any two rooms line up.
---@class Room
---@field time integer Seconds it adds to a rescue's time limit
---@field rows string[] As Layout.new reads them, with " " for outside the room. A whole number of
--- cells each way. A cell that is all outside is not part of the room.

return {
	--- In tiles
	cellWidth = 12,
	cellHeight = 10,
	--- Tiles across, in the middle of a cell's edge
	doorwayWidth = 2,
}
