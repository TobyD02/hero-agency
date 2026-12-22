local class = require("core.class")

--- The civilian a unit has taken on to save, if any
---@class SaveTask
---@field _saver Unit
---@field _civilian Civilian?
---@field _ordered boolean Whether the player asked for it
local SaveTask = class()

---@param saver Unit
---@return SaveTask
function SaveTask.new(saver)
	return setmetatable({ _saver = saver }, SaveTask) --[[@as SaveTask]]
end

--- Changing civilian loses the save under way. Taking the same one again does not.
---@param self SaveTask
---@param civilian Civilian?
---@param ordered boolean? Whether the player asked for it
function SaveTask:take(civilian, ordered)
	if civilian ~= self._civilian then
		self:drop()
		self._civilian = civilian
	end
	self._ordered = ordered == true
end

---@param self SaveTask
function SaveTask:drop()
	if self._civilian then
		self._civilian:release(self._saver)
		self._civilian = nil
	end
end

---@param self SaveTask
---@return boolean
function SaveTask:isOrdered()
	return self:get() ~= nil and self._ordered
end

--- The civilian, until they are saved
---@param self SaveTask
---@return Civilian?
function SaveTask:get()
	if self._civilian and self._civilian:isSaved() then
		self._civilian = nil
	end

	return self._civilian
end

return SaveTask
