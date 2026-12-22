local class = require("core.class")

--- Who is being sent on a mission, chosen from those fit to go and no more than a squad holds
---@class SquadChoice
---@field _fit Person[]
---@field _most integer
---@field _chosen table<integer, boolean> By ID
local SquadChoice = class()

--- Starts with as many of the fit chosen as there is room for
---@param fit Person[]
---@param most integer
---@return SquadChoice
function SquadChoice.new(fit, most)
	local chosen = {}
	for index = 1, math.min(#fit, most) do
		chosen[fit[index].id] = true
	end

	local self = setmetatable({ _fit = fit, _most = most, _chosen = chosen }, SquadChoice)
	return self --[[@as SquadChoice]]
end

---@param self SquadChoice
---@param id integer
---@return boolean
function SquadChoice:isChosen(id)
	return self._chosen[id] == true
end

--- The chosen, in the order the fit are listed
---@param self SquadChoice
---@return Person[]
function SquadChoice:getChosen()
	local people = {}
	for _, person in ipairs(self._fit) do
		if self._chosen[person.id] then
			table.insert(people, person)
		end
	end

	return people
end

---@param self SquadChoice
---@return boolean
function SquadChoice:isFull()
	return #self:getChosen() >= self._most
end

--- Takes someone off, or adds them if they are fit and there is room
---@param self SquadChoice
---@param id integer
function SquadChoice:toggle(id)
	if self._chosen[id] then
		self._chosen[id] = nil
		return
	end
	if self:isFull() then
		return
	end

	for _, person in ipairs(self._fit) do
		if person.id == id then
			self._chosen[id] = true
		end
	end
end

return SquadChoice
