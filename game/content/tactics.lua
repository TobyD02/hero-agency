--- Something a character can be doing, if it has the means and there is something to do it to
---@alias ActionId "revive"|"heal"|"support"|"sneak"|"block"|"attack"|"save"|"explore"

--- How a character has been set to act: each action's priority, from 1 (highest) to 4. One left
--- out is off.
---@alias ActionPriorities table<ActionId, integer>

---@class TacticsContent
---@field actions { id: ActionId, label: string }[] Of two on the same priority, the first goes first
---@field highest integer
---@field lowest integer

---@type TacticsContent
return {
	actions = {
		{ id = "revive", label = "Revive" },
		{ id = "heal", label = "Heal" },
		{ id = "support", label = "Support" },
		{ id = "sneak", label = "Sneak" },
		{ id = "block", label = "Block" },
		{ id = "attack", label = "Attack" },
		{ id = "save", label = "Save" },
		{ id = "explore", label = "Explore" },
	},
	highest = 1,
	lowest = 4,
}
