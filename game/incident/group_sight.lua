local class = require("core.class")

--- Narrows the enemies the squad sees to those one hero goes by: those in line of sight of someone up
--- in their group, those attacking someone in it, and any that the hero is already after or is made to
--- go for. So a group leaves another's fight alone.
---@class GroupSight
---@field _groups Groups
---@field _vision Vision
---@field _threats Threats
---@field _taunts Taunts
local GroupSight = class()

---@param groups Groups
---@param vision Vision
---@param threats Threats
---@param taunts Taunts
---@return GroupSight
function GroupSight.new(groups, vision, threats, taunts)
	local self = { _groups = groups, _vision = vision, _threats = threats, _taunts = taunts }
	return setmetatable(self, GroupSight) --[[@as GroupSight]]
end

--- The enemies a hero has reason to go by wherever their group is
---@param self GroupSight
---@param unit Unit
---@param members Unit[] Their group
---@return table<Unit, boolean>
function GroupSight:_concerns(unit, members)
	local found = {}
	for _, member in ipairs(members) do
		local attacker = self._threats:getAttacker(member)
		if attacker then
			found[attacker] = true
		end
	end
	for _, order in ipairs(unit:getInstructions():getAll()) do
		if order.target then
			found[order.target] = true
		end
	end
	local taunter = self._taunts:getTaunter(unit)
	if taunter then
		found[taunter] = true
	end
	-- Once after one, it is kept to for as long as any hero sees it
	local quarry = unit:getChase():getQuarry()
	if quarry and unit:getTactics():lists("attack") then
		found[quarry] = true
	end

	return found
end

---@param unit Unit
---@return integer x
---@return integer y
local function tileOf(unit)
	local x, y = unit:getPosition():xy()
	return math.floor(x + 0.5), math.floor(y + 0.5)
end

--- Whether anyone up of some has a line of sight to an enemy
---@param self GroupSight
---@param members Unit[]
---@param enemy Unit
---@return boolean
function GroupSight:_watches(members, enemy)
	local x, y = tileOf(enemy)
	for _, member in ipairs(members) do
		if member:isAlive() then
			local fromX, fromY = tileOf(member)
			if self._vision:canSee(fromX, fromY, x, y) then
				return true
			end
		end
	end

	return false
end

---@param self GroupSight
---@param unit Unit
---@param seen Unit[] The enemies the unit's team sees
---@return Unit[] enemies All of them for anyone but a hero
function GroupSight:narrow(unit, seen)
	if not self._groups:numberOf(unit) then
		return seen
	end

	local members = self._groups:membersOf(unit)
	local concerns = self:_concerns(unit, members)
	local enemies = {}
	for _, enemy in ipairs(seen) do
		if concerns[enemy] or self:_watches(members, enemy) then
			table.insert(enemies, enemy)
		end
	end

	return enemies
end

return GroupSight
