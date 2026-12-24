# 24. Telling sides apart

**Goal:** heroes, civilians and villains can be told apart at a glance in an incident.

**Done when**

- Each character has a thin outline following the shape of their sprite: green for heroes, yellow for
  civilians, red for villains, the boss included.
- It stays one sprite pixel wide at every zoom step, and is sharp.
- It still reads with what is drawn on characters now: the selection, the hit and heal flashes, the fading
  of a hidden hero, the downed, and the buff and taunt marks if any.
- The minimap's marks use the same three colours, kept in one place in `game/config/look.lua`.
- With the shader failing to compile, the game runs without outlines and logs a warning.

**Read:** `DESIGN.md` Incident; `ARCHITECTURE.md` Core (`graphics/`, `nodes/`) and `incident/` (`IncidentView`).

**Likely files:** a new outline module in `core/graphics/`, given its colour, `core/nodes/sprite.lua`,
`game/incident/incident_view.lua` (368 lines, so put new drawing elsewhere), `minimap_view.lua`,
`config/look.lua`.

**Out of scope:** colour-blind settings, new sprites, portraits in the hero panels.

**Notes:** neighbouring sprites on the sheet are 1 pixel apart, so an outline must not pick up the next
sprite, and it needs room outside the sprite's own quad.

**Decisions**

- The line follows edges up, down and across only, not corners, to keep it thin.
- Side colours: green, a lemon yellow (apart from the selection's gold) and red, the same on the minimap.
- A downed hero's outline is darkened to 0.6, less than the sprite; a hidden hero's fades with the sprite.
- Hit and heal flashes tint the sprite only, so the outline keeps the side's colour.
- The selected hero's ring and label stay gold, and the minimap's selection ring white.
- There are no buff or taunt marks on characters, only floating words, so nothing to fit them with.
- The sprites are made in a new `game/incident/character_sprites.lua`, to keep `IncidentView` short.
