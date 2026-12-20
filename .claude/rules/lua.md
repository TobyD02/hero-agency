---
paths:
  - "**/*.lua"
---

# Lua conventions

## Annotations (LuaLS)

- Every named function has `---@param` for each parameter and `---@return` if it returns a value.
  Unused parameters start with `_` and may be left out.
- Every class has `---@class` with a `---@field` for each instance field.
- Optional values are `Type?`. Fixed string sets are `---@alias`. Lists are `Type[]`.
- Don't silence a warning with `---@diagnostic` or `any` unless there is no typed way; say why in the comment.

## Classes

One file per class. Create it with `core/class.lua`, construct with `.new`, call methods with `:`.

```lua
local class = require("core.class")
local Node = require("core.nodes.node")

---@class Enemy : Node
---@field _health number
local Enemy = class(Node)

---@param health number
---@return Enemy
function Enemy.new(health)
	local self = setmetatable(Node.new(), Enemy) --[[@as Enemy]]
	self._health = health
	return self
end

return Enemy
```

- Start from the parent's `new()`, then set fields on `self`, never on the class table.
- Fields starting with `_` belong to the class: other classes use methods.
  Plain data records may have public fields without `_`.

## General

- Everything is `local`; no new globals.
- `require` uses dot paths from the project root.
- `Vec2` is mutable (`move` changes it in place). Never mutate `Vec2.ZERO`, `Vec2.ONE` and the other shared values.
- Load images and other assets once, in a constructor or `onEnter`, not in `update` or `draw`.
- Indent with tabs.
- No magic numbers: name them. Game balance values go in `game/config/`; looks and layout are
  constants at the top of the file. `0`, `1` and halving to centre something are fine.
