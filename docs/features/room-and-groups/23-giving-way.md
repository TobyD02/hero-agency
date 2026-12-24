# 23. Giving way

**Goal:** nobody is stuck behind a friend who has nothing to do, and a crowd is cheap to find paths in.

**Done when**

- A unit with nothing to do steps to a free tile near by when a friend needs its tile, or has no way past
  it to anywhere they can stop.
- A unit that wants to attack in melee and has no free place beside its target swaps with a friend who
  stands beside that target and is not fighting. Both walk to each other's tile.
- Nobody attacking, blocking, treating, being treated or saving is moved, nor anyone with Auto off, under
  an order or fleeing.
- It is the same for heroes and villains, and nobody is moved for an enemy.
- Two units never swap back and forth, and one moved does not return at once to where it was in the way.
- A unit crowded out from its target no longer searches everywhere it can reach each frame: the answer is
  kept until something near changes, or the search is bounded. Delete the line in `TECHNICAL_DEBT.md`.
- The time for one `Incident:update` with 8 heroes against 9 villains fighting in and around one doorway
  is measured before and after, average and worst, and is in the PR.

**Read:** `DESIGN.md` Incident (making room), Orders and Auto, How actions play; `ARCHITECTURE.md` `incident/`.

**Likely files:** a new module for who makes room, `navigator.lua`, `engaging.lua`, `behaviour.lua`,
`occupancy.lua`, `parts.lua`, a new spec.

**Out of scope:** formations, holding positions, ranged attacks, groups.

**Notes:** `unit.lua` (386 lines) and `incident.lua` (384) are close to the limit of 400. Units already walk
past friends (`Navigator:followRoute`, `_pushThrough`) but cannot stop on the same tile.

**Decisions**
