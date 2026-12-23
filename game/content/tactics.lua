--- Something a character can be doing, if it has the means and there is something to do it to. It
--- only treats under an order, so that has no priority.
---@alias ActionId "revive"|"heal"|"support"|"block"|"attack"|"save"|"explore"|"treat"

--- How a character has been set to act: each action's priority, from 1 (highest) to 4. One left
--- out is off.
---@alias ActionPriorities table<ActionId, integer>

--- What a character does when attacked
---@alias Reaction "fight"|"ignore"|"flee"

---@class TacticsContent
---@field reactions { id: Reaction, label: string }[] In the order a click goes through them
---@field actions { id: ActionId, label: string }[] Of two on the same priority, the first goes first
---@field highest integer
---@field lowest integer

---@type TacticsContent
return {
	actions = {
		{ id = "revive", label = "Revive" },
		{ id = "heal", label = "Heal" },
		{ id = "support", label = "Support" },
		{ id = "block", label = "Block" },
		{ id = "attack", label = "Attack" },
		{ id = "save", label = "Save" },
		{ id = "explore", label = "Explore" },
	},
	reactions = {
		{ id = "fight", label = "Fight" },
		{ id = "ignore", label = "Ignore" },
		{ id = "flee", label = "Flee" },
	},
	highest = 1,
	lowest = 4,
}
