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

--- Called when a key is pressed
---@param _key string
function Scene:keypressed(_key) end

--- Called when the wheel is moved
---@param _x number
---@param _y number
function Scene:wheelmoved(_x, _y) end

--- Called when a mouse button is pressed, in screen coordinates
---@param _x number
---@param _y number
---@param _button number
function Scene:mousepressed(_x, _y, _button) end

--- Called when a mouse button is released, in screen coordinates
---@param _x number
---@param _y number
---@param _button number
function Scene:mousereleased(_x, _y, _button) end

--- Called when the mouse is moved, in screen coordinates
---@param _x number
---@param _y number
---@param _dx number
---@param _dy number
function Scene:mousemoved(_x, _y, _dx, _dy) end

return Scene
