# Technical debt

Known problems in existing code that are not being fixed yet. Features belong in `ROADMAP.md`.

- One line each: where it is, then what is wrong. No explanations or solutions.
- Delete the line in the change that fixes it.

## Open

- `game/`: the same sprite sheet is loaded separately in several places, on each scene entry.
- `core/math/vec2.lua`: shared constants (`Vec2.ONE` etc.) are mutable and held by reference.
- `game/`, `core/ui/button.lua`: shapes drawn directly with `love.graphics` need replacing with sprites.
- `spec/`: tests repeat values from `game/config/`, so tuning them breaks tests.
- Civilians are not `Person` records like heroes.
- `game/scenes/hero_scene.lua`: the longest ability lines run under the offer column.
- `game/incident/hero_panel.lua`: a buffed ability is worded as "(no Focus)" in what a hero is doing.
- `game/incident/`: downed heroes in a corridor can leave both sides unable to reach each other, with revive repeating forever.
- `game/incident/navigator.lua`: a unit crowded out from its target searches all it can reach every frame.
