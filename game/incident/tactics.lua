local class = require("core.class")
local lists = require("game.content.tactics")

--- How a unit has been set to act: its priority, and the list of actions that gives it
---@class Tactics
---@field _loadout Loadout Decides which actions are open
---@field _priority UnitPriority
local Tactics = class()

---@param loadout Loadout
---@return Tactics
function Tactics.new(loadout)
	return setmetatable({ _loadout = loadout, _priority = "fight" }, Tactics) --[[@as Tactics]]
end

---@param self Tactics
---@return UnitPriority
function Tactics:getPriority()
	return self._priority
end

--- Whether its abilities allow a priority. Anyone can fight and save civilians.
---@param self Tactics
---@param priority UnitPriority
---@return boolean
function Tactics:can(priority)
	return priority ~= "support" or self._loadout:getActive("support") ~= nil
end

---@param self Tactics
---@param priority UnitPriority One it can take
function Tactics:setPriority(priority)
	self._priority = priority
end

--- What the unit does by itself, highest first: its priority's list, without what it has no ability
--- in use for
---@param self Tactics
---@return ActionId[] actions A new list each time
function Tactics:getActions()
	local actions = {}
	for _, action in ipairs(lists[self._priority]) do
		if action == "save" or self._loadout:getAbility(action) then
			table.insert(actions, action)
		end
	end

	return actions
end

---@param self Tactics
---@param action ActionId
---@return boolean
function Tactics:lists(action)
	for _, listed in ipairs(self:getActions()) do
		if listed == action then
			return true
		end
	end

	return false
end

--- Whether it sees to friends and leaves enemies alone
---@param self Tactics
---@return boolean
function Tactics:isSupporting()
	return not (self:lists("attack") or self:lists("block"))
end

return Tactics
