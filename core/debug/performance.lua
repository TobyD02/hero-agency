local class = require("core.class")

local KB_PER_MB = 1024
local BYTES_PER_MB = KB_PER_MB * KB_PER_MB

--- Read each frame, from whatever the game runs on
---@class PerformanceSources
---@field fps fun(): number
---@field luaMemory fun(): number In kilobytes
---@field textureMemory fun(): number In bytes

--- The debug window showing how fast the game runs and what memory it uses
---@class Performance
---@field _sources PerformanceSources
local Performance = class()

---@param sources PerformanceSources
---@return Performance
function Performance.new(sources)
	local self = setmetatable({ _sources = sources }, Performance)
	return self --[[@as Performance]]
end

--- Adds the window's contents
---@param gui OverlayGui
function Performance:draw(gui)
	gui.Text(string.format("FPS: %d", self._sources.fps()))
	gui.Text(string.format("Lua memory: %.1f MB", self._sources.luaMemory() / KB_PER_MB))
	gui.Text(string.format("Texture memory: %.2f MB", self._sources.textureMemory() / BYTES_PER_MB))
end

return Performance
