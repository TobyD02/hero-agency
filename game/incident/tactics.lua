local class = require("core.class")
local content = require("game.content.tactics")

--- How a unit has been set to act: a priority for each action it is to take
---@class Tactics
---@field _loadout Loadout Decides which actions are open
---@field _priorities ActionPriorities
---@field _reaction Reaction What it does when attacked
local Tactics = class()

---@param loadout Loadout
---@param priorities ActionPriorities What it starts with, which is copied
---@param reaction Reaction? To ignore attacks if left out
---@return Tactics
function Tactics.new(loadout, priorities, reaction)
	local self = setmetatable({ _loadout = loadout, _priorities = {}, _reaction = reaction or "ignore" }, Tactics) --[[@as Tactics]]
	self:setAll(priorities)
	return self
end

---@param self Tactics
---@param action ActionId
---@return integer? priority Nil if it is off
function Tactics:get(action)
	return self._priorities[action]
end

---@param self Tactics
---@return ActionPriorities priorities A new table each time
function Tactics:getAll()
	local all = {}
	for action, priority in pairs(self._priorities) do
		all[action] = priority
	end

	return all
end

---@param self Tactics
---@param action ActionId
---@param priority integer? Nil to turn it off
function Tactics:set(action, priority)
	self._priorities[action] = priority
end

--- Replaces every priority. Actions left out are off, and any there is no such action for, as an old
--- save may have, is ignored.
---@param self Tactics
---@param priorities ActionPriorities
function Tactics:setAll(priorities)
	self._priorities = {}
	for _, action in ipairs(content.actions) do
		self._priorities[action.id] = priorities[action.id]
	end
end

---@param self Tactics
---@return Reaction
function Tactics:getReaction()
	return self._reaction
end

---@param self Tactics
---@param reaction Reaction
function Tactics:setReaction(reaction)
	self._reaction = reaction
end

--- What takes no ability
---@type table<ActionId, boolean>
local UNAIDED = { save = true, explore = true }

--- Whether it has the means. Anyone can save civilians and explore.
---@param self Tactics
---@param action ActionId
---@return boolean
function Tactics:isOpen(action)
	return UNAIDED[action] or self._loadout:getAbility(action) ~= nil
end

--- Whether an action is on and open to it
---@param self Tactics
---@param action ActionId
---@return boolean
function Tactics:lists(action)
	return self._priorities[action] ~= nil and self:isOpen(action)
end

--- Whether it takes turns at blocking and attacking, which it does with both on the same priority
---@param self Tactics
---@return boolean
function Tactics:takesTurns()
	return self:lists("block") and self:lists("attack") and self:get("block") == self:get("attack")
end

--- What the unit does by itself, highest first. Taking turns, it attacks when it is ready to and
--- blocks while waiting to.
---@param self Tactics
---@param ready boolean Whether it could attack now
---@return ActionId[] actions A new list each time
function Tactics:getActions(ready)
	local takesTurns = self:takesTurns()
	local found = {}

	for column, action in ipairs(content.actions) do
		if self:lists(action.id) then
			local place = column --[[@as number]]
			if takesTurns and ready and action.id == "attack" then
				-- Just ahead of block
				place = column - 1.5
			end
			table.insert(found, { id = action.id, priority = self._priorities[action.id], place = place })
		end
	end

	table.sort(found, function(first, second)
		if first.priority ~= second.priority then
			return first.priority < second.priority
		end
		return first.place < second.place
	end)

	local actions = {}
	for index, entry in ipairs(found) do
		actions[index] = entry.id
	end

	return actions
end

--- Whether it leaves enemies alone, going after none by itself
---@param self Tactics
---@return boolean
function Tactics:isHoldingBack()
	return not self:lists("attack")
end

return Tactics
