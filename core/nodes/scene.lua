local Node = require("core.nodes.node")

---@class Scene : Node
local Scene = {}
Scene.__index = Scene

setmetatable(Scene, { __index = Node })

---@generic TScene : Scene
---@param self TScene
---@return TScene
function Scene:new()
	local obj = Node:new()
	setmetatable(obj, self)
	return obj
end

function Scene:onEnter()
	-- Called when the scene becomes active
end

function Scene:onExit()
	-- Called when the scene is replaced
end

---@param self Scene
---@param dt number
function Scene:update(dt)
	-- Called when the scene should be updated
end

---@param self Scene
function Scene:draw()
	-- Called when the scene drawn
end

---@param self Scene
---@param x number
---@param y number
function Scene:wheelmoved(x, y)
	-- Called when the wheel is moved
end

return Scene
