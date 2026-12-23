local class = require("core.class")

--- What the enemy teams know of one unit: which have a line of sight to it, and which have noticed it
---@class Cover
---@field _attributes Attributes Says whether it is sneaking
---@field _watched table<Noticing, boolean>
---@field _noticed table<Noticing, boolean>
local Cover = class()

---@param attributes Attributes
---@return Cover
function Cover.new(attributes)
	return setmetatable({ _attributes = attributes, _watched = {}, _noticed = {} }, Cover) --[[@as Cover]]
end

---@param self Cover
---@param by Noticing One enemy team's
---@param watched boolean Whether anyone in it has a line of sight
---@param noticed boolean Whether it has noticed the unit
function Cover:set(by, watched, noticed)
	self._watched[by] = watched or nil
	self._noticed[by] = noticed or nil
end

--- Whether any enemy has a line of sight to it, noticed or not
---@param self Cover
---@return boolean
function Cover:isWatched()
	return next(self._watched) ~= nil
end

---@param self Cover
---@return boolean
function Cover:isNoticed()
	return next(self._noticed) ~= nil
end

--- Whether it is sneaking and no enemy team has noticed it
---@param self Cover
---@return boolean
function Cover:isHidden()
	return self._attributes:isSneaking() and not self:isNoticed()
end

return Cover
