# 22. Bigger rooms

**Goal:** incidents have space to fight in and to get round each other.

**Done when**

- A cell is 18 by 14 tiles and a doorway 4 wide, in `game/incident/room.lua`.
- All twelve rooms are redrawn to that size, not just stretched. Each keeps its character (its opening
  comment) and has no passage narrower than 4 tiles between its parts, except for doors inside a room
  such as Offices, which are at least 2 wide.
- Large open rooms have some cover, such as pillars or low walls, so that sight and sneaking matter.
- Each room keeps the number of villain, civilian and boss places it has now, and a start room its 8
  hero places. Villains of one room are still placed together as a team.
- Each room's rescue time is scaled to the longer walks. Check by simulation that a squad left to itself
  saves about as large a share of civilians as before the change, and give both figures in the PR.
- Distances in `game/config/incident.lua` that were chosen for the old rooms are looked at again
  (`exploreReach` and what goes with it, `buffEnemyWithin`). Sight stays 10.
- The minimap, camera limits and starting view work with the biggest layouts.

**Read:** `DESIGN.md` Incident; `ROADMAP.md` Incident generation; `ARCHITECTURE.md` `incident/` (`Generator`).

**Likely files:** `game/incident/room.lua`, `rooms/*.lua`, `config/incident.lua`, `minimap.lua`,
`spec/game/incident/generator_spec.lua`, `arrangement_spec.lua`.

**Out of scope:** new rooms, the number of rooms or villains, how people move, squad size.

**Notes:** `Generator` and `Arrangement` take the sizes from `room.lua`, but specs may hold rows of the
old size. Simulations are throwaway scripts: don't commit them.

**Decisions**
