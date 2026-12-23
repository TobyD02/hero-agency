local class = require("core.class")

--- What is under a point given in tiles, of what the player can pick out
---@class Picker
---@field _heroes Unit[]
---@field _villains Unit[]
---@field _civilians Civilian[]
---@field _visibility Visibility
local Picker = class()

---@param heroes Unit[]
---@param villains Unit[]
---@param civilians Civilian[]
---@param visibility Visibility
---@return Picker
function Picker.new(heroes, villains, civilians, visibility)
	local self = { _heroes = heroes, _villains = villains, _civilians = civilians, _visibility = visibility }
	return setmetatable(self, Picker) --[[@as Picker]]
end

---@param units Unit[]
---@param x number
---@param y number
---@param downed boolean? Whether it is one who is down that is wanted
---@return Unit? unit The one still up, or down, covering the point
local function unitAt(units, x, y, downed)
	for _, unit in ipairs(units) do
		local unitX, unitY = unit:getPosition():xy()
		if unit:isAlive() ~= (downed == true) and math.abs(x - unitX) <= 0.5 and math.abs(y - unitY) <= 0.5 then
			return unit
		end
	end
end

--- The hero still up covering a point given in tiles
---@param self Picker
---@param x number
---@param y number
---@return Unit?
function Picker:heroAt(x, y)
	return unitAt(self._heroes, x, y)
end

--- The hero covering a point given in tiles, up or down: the one who is up, where both are
---@param self Picker
---@param x number
---@param y number
---@return Unit?
function Picker:friendAt(x, y)
	return unitAt(self._heroes, x, y) or unitAt(self._heroes, x, y, true)
end

--- The villain still up and in sight covering a point given in tiles
---@param self Picker
---@param x number
---@param y number
---@return Unit?
function Picker:villainAt(x, y)
	local villain = unitAt(self._villains, x, y)
	if villain and self._visibility:sees(villain) then
		return villain
	end
end

--- The civilian still waiting, once seen, who covers a point given in tiles
---@param self Picker
---@param x number
---@param y number
---@return Civilian?
function Picker:civilianAt(x, y)
	for _, civilian in ipairs(self._civilians) do
		local civilianX, civilianY = civilian:getPosition():xy()
		local covers = math.abs(x - civilianX) <= 0.5 and math.abs(y - civilianY) <= 0.5
		if covers and not civilian:isSaved() and self._visibility:hasFound(civilian) then
			return civilian
		end
	end
end

return Picker
