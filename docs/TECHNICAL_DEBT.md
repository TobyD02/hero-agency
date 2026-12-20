# Technical debt

Known problems in existing code that are not being fixed yet. Features belong in `ROADMAP.md`.

- One line each: where it is, then what is wrong. No explanations or solutions.
- Delete the line in the change that fixes it.

## Open

- `core/nodes/camera.lua`: stored scale can drift from the clamped scale in `gamera`, so zooming back lags.
- `game/scenes`, `game/encounter_stage`: movement is per frame, ignoring `dt`.
- `game/`: the same sprite sheet is loaded separately in several places, on each scene entry.
- `game/encounter_map/encounter_map.lua`: sprites live in a module-level table rebuilt by every `new()`.
- `core/math/vec2.lua`: shared constants (`Vec2.ONE` etc.) are mutable and held by reference.
