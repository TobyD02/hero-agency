--- Something a character can be doing, if it has the means and there is something to do it to
---@alias ActionId "revive"|"heal"|"support"|"block"|"attack"|"save"

--- How a character has been set to act: each action's priority, from 1 (highest) to 4. One left
--- out is off.
---@alias ActionPriorities table<ActionId, integer>

---@class TacticsContent
---@field actions { id: ActionId, label: string }[] Of two on the same priority, the first goes first
---@field highest integer
---@field lowest integer
---@field hero ActionPriorities What a new hero starts with
---@field villain ActionPriorities

---@type TacticsContent
return {
	actions = {
		{ id = "revive", label = "Revive" },
		{ id = "heal", label = "Heal" },
		{ id = "support", label = "Support" },
		{ id = "block", label = "Block" },
		{ id = "attack", label = "Attack" },
		{ id = "save", label = "Save" },
	},
	highest = 1,
	lowest = 4,
	hero = { revive = 1, heal = 2, support = 2, attack = 3, save = 2 },
	villain = { attack = 3 },
}
