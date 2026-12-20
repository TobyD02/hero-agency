--- Creates a class table, optionally inheriting from a parent class.
--- Declare the type with `---@class Name : Parent` above the result so LuaLS can follow it.
--- Metamethods (`__add`, `__eq`, ...) are not inherited.
---@param parent table?
---@return table
local function class(parent)
	local c = {}
	c.__index = c

	if parent then
		setmetatable(c, { __index = parent })
	end

	return c
end

return class
