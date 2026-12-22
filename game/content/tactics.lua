--- Something a character can be doing, if it has the means and there is something to do it to
---@alias ActionId "revive"|"heal"|"block"|"attack"|"save"

--- The ready-made list of each priority, highest first. An action the character has no ability in
--- use for is left out, so only one of block and attack is on.
---@type table<UnitPriority, ActionId[]>
return {
	fight = { "block", "attack" },
	support = { "revive", "heal" },
	objective = { "save", "block", "attack" },
}
