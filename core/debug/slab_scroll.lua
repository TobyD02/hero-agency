--- Scrolling that Slab has no public call for. Require it only after Slab, which it reaches into.
local Region = require("lib.Slab.Internal.UI.Region")
local Window = require("lib.Slab.Internal.UI.Window")

--- Further than any content is long: Slab stops at the end
local PAST_THE_END = 1e9

--- Scrolls a list box of the current window to its end. Call it before `BeginListBox`: the box then
--- places its content from the new position, while moving it afterwards would move what is drawn.
---@param listId string
return function(listId)
	Region.Translate(Window.GetItemId(listId), 0, -PAST_THE_END)
end
