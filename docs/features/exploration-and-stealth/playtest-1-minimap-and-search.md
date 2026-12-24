# Playtest 1: a minimap, and searching for whoever is left

**Goal:** the player can see the shape of the place and where everyone is, and heroes don't stand idle
with a villain still about.

**Done when**

Minimap
- A small box at the top left of an incident shows the whole of what is discovered, scaled to fit and
  centred: floor and walls, with what is in sight now brighter, as the map does.
- On it are the heroes (the selected ones marked, the downed dimmed), the villains and civilians the
  map itself would show, and an outline of what the camera shows. Nothing undiscovered or hidden is
  given away, by its size or shape either.
- Clicking or dragging on it with the select button moves the camera there. Such a click does nothing
  on the map behind it.
- It clears the title, the hero panels, the game log and the debug menu bar at 1280x720 and 960x540,
  and in fullscreen. It is hidden once the incident is decided, as the other controls are.
- It is cheap: tiles are only worked out again when `Visibility:getRevision` changes.
- Placing, scaling, what it shows and turning a point into a tile are tested without LÖVE.

Searching
- With Explore on, nothing left to uncover that they can reach, no enemy in sight and a villain still
  up, a hero goes to the discovered floor out of sight that was seen longest ago. Several spread out,
  as when exploring. It is part of the explore action, at its priority, and sneaking applies.
- They must not know anything the player doesn't: that a villain is left is fine, where is not.
- With no villain left (in a rescue) they stop, as now.
- A place is kept until it is seen. Test that heroes find a boss standing in a room already
  discovered, and that searching goes on past the first place if nobody is there.

**Read:** `DESIGN.md` (Sight, Exploring), `ARCHITECTURE.md` on `Visibility`, `Exploring` and the UI.

**Likely files:** new `incident/minimap.lua` (and a class for its drawing if that is a second job),
`incident_scene.lua` (389 of 400 lines), `incident_view.lua`, `exploring.lua`, `visibility.lua`,
`core/nodes/camera.lua`.

**Out of scope:** the camera following heroes. `behaviour.lua`, `turns.lua`, `unit.lua`,
`priority_grid.lua`, `controls.lua` and `hero_panel.lua`, which another worker has.

**Decisions**

- The minimap is 220 by 160 at the top left, with no limit on how big its tiles get early on.
- An outline reaching past what is discovered is cut off at the box's edges, so zoomed out it may lie along the border.
- A click on it plays no sound.
- "Seen longest ago" comes before how near it is, so a hero may cross the map to the oldest place.
- A place being searched is kept to even if the walk there uncovers something new.
- Searching shows as "Exploring" on the hero panel.
- `incident_scene.lua` was at its line limit, so the top words moved to `heading.lua` and those in the world to `world_words.lua`.
