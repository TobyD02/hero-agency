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
---@param _input Input
function Scene:onEnter(_input) end

--- Called when the scene is replaced
function Scene:onExit() end

--- Called when the scene should be updated
---@param _dt number
function Scene:update(_dt) end

--- Called when the scene is drawn
function Scene:draw() end

--- Called once the scene is active, and whenever the window changes size
---@param _width number
---@param _height number
function Scene:resize(_width, _height) end

--- Called when the player gives a command
---@param _command Command
function Scene:command(_command) end

--- Called when the wheel is moved
---@param _x number
---@param _y number
function Scene:wheelmoved(_x, _y) end

--- Called when the mouse is moved, in window coordinates
---@param _x number
---@param _y number
---@param _dx number
---@param _dy number
function Scene:mousemoved(_x, _y, _dx, _dy) end

return Scene
