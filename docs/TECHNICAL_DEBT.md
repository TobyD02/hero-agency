# Technical debt

Known problems in existing code that are not being fixed yet. Features belong in `ROADMAP.md`.

- One line each: where it is, then what is wrong. No explanations or solutions.
- Delete the line in the change that fixes it.

## Open

- `core/nodes/camera.lua`: stored scale can drift from the clamped scale in `gamera`, so zooming back lags.
- `game/`: the same sprite sheet is loaded separately in several places, on each scene entry.
- `core/math/vec2.lua`: shared constants (`Vec2.ONE` etc.) are mutable and held by reference.
- `game/`, `core/ui/button.lua`: shapes drawn directly with `love.graphics` need replacing with sprites.
- `spec/`: tests repeat values from `game/config/`, so tuning them breaks tests.
