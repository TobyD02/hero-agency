--- Scrolling that Slab has no public call for. Require it only after Slab, which it reaches into. Both
--- functions act on a list box of the current window, and are called before its `BeginListBox`.
local Region = require("lib.Slab.Internal.UI.Region")
local Window = require("lib.Slab.Internal.UI.Window")

--- Further than any content is long: Slab stops at the end
local PAST_THE_END = 1e9

local SlabScroll = {}

--- The box then places its content from the new position, while moving it after `BeginListBox` would
--- move what is drawn.
---@param listId string
function SlabScroll.toBottom(listId)
	Region.Translate(Window.GetItemId(listId), 0, -PAST_THE_END)
end

--- Whether the player is scrolling the box, other than by wheeling down. Slab can't say which way its
--- scroll bar is dragged.
---@param listId string
---@return boolean
function SlabScroll.isScrollingUp(listId)
	local _, wheelY = Region.GetWheelDelta()
	return Region.IsScrolling(Window.GetItemId(listId)) == true and wheelY >= 0
end

return SlabScroll
