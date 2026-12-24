# 25. Groups

**Goal:** the player can split the squad into groups, choose who leads each, and select one at once.

**Done when**

- Everyone is in group 1 to start with. Dragging a portrait onto another hero's panel moves the hero to
  that group, and dropping it clear of the panels gives them a new group with the lowest free number.
  What will happen shows while dragging. A click on a portrait still selects.
- Panels are ordered by group, each group with its number and a gap from the next. They still fit at
  1280x720 with 4 heroes in 4 groups.
- Number keys select everyone up in that group, through `bindings.lua`, and the on-screen help says so.
- Each panel has a mark for the leader. A click on it makes that hero the group's chosen leader, and a
  click on the chosen one goes back to choosing by role. A leader by role is shown differently from a
  chosen one. Moving to another group drops the choice.
- Groups and chosen leaders are kept in each person's `setup`, so they last between incidents and
  missions. A save without them loads with everyone in group 1.
- The leader in play already goes by the choice while there is one group. Several groups still explore
  as one party until milestone 26.
- It all works while paused, and a drag begun on a portrait never draws a selection box in the world.

**Read:** `DESIGN.md` Groups, Exploring, Hero panel; `CAMPAIGN.md` Saved data; `ARCHITECTURE.md` `incident/`, `input/`.

**Likely files:** a new `game/incident/groups.lua` (rules, tested), a new module for the drag, `hero_panel.lua`
(372 lines) and `incident_scene.lua` (389): split them by job first; `controls.lua`, `selection.lua`,
`unit_setup.lua`, `exploring_party.lua`, `config/bindings.lua`.

**Out of scope:** what groups do by themselves (26), making groups before a mission, naming them.

**Decisions**

- The leader mark is at the right of the name: filled "Leader" if chosen, outlined "Leader" if by role,
  dim "Lead" otherwise. A chosen one who is not exploring stays filled, and the stand-in is outlined.
- With several groups the marks show each group's own leader, though until 26 all explore as one party
  by role, ignoring the choices.
- A group's heading counts as that group when a portrait is dropped. The gap between two groups changes
  nothing, and nor does dropping clear of the panels for one already alone.
- A number key for a group with nobody up leaves the selection as it was.
- Group numbers are kept as they are, so a squad picked from different missions may skip some. Of two
  chosen leaders brought into one group, the first in the squad stays.
- The scene's camera handling and help text moved to `incident_camera.lua` and `incident_help.lua`.
  `exploring.lua` and `parts.lua` hand the groups to `ExploringParty`.
