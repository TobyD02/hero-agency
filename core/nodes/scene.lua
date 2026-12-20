local class = require("core.class")
local Node = require("core.nodes.node")

---@class Scene : Node
local Scene = class(Node)

---@return Scene
function Scene.new()
	local self = setmetatable(Node.new(), Scene)
	return self --[[@as Scene]]
end

--- Called when the scene becomes active
function Scene:onEnter() end

--- Called when the scene is replaced
function Scene:onExit() end

--- Called when the scene should be updated
---@param _dt number
function Scene:update(_dt) end

--- Called when the scene is drawn
function Scene:draw() end

--- Called when the wheel is moved
---@param _x number
---@param _y number
function Scene:wheelmoved(_x, _y) end

return Scene
