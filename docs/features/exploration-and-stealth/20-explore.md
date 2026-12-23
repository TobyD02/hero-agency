# 20. Explore

**Goal:** heroes can uncover the layout by themselves.

**Done when**

- Explore is an action in the grid, in the last column. A hero taking it walks to a reachable tile from
  which undiscovered ones can be seen, and it has nothing to do once there are none.
- Every hero starts with it on, at 4. Heroes in an existing save get it too, once: a player who then turns
  it off is not overruled.
- Several explorers spread out where there is a choice, and one does not turn back and forth between
  two places much alike.
- Seeing an enemy, a hurt friend or a civilian interrupts it by the usual priorities, and it resumes.
- Someone waiting for Stamina or a cooldown with an enemy in sight does not wander off to explore.
- It is not open to villains.
- A squad with everything on can finish a combat incident and a rescue without orders.
- The hero panel says when someone is exploring.

**Read:** `DESIGN.md` Exploration and stealth (Exploring), Tactics; `ARCHITECTURE.md` `incident/`.

**Likely files:** a new `game/incident/exploring.lua`, `game/content/tactics.lua`, `content/roles.lua`,
`people/roles.lua`, `parts.lua`, `unit_setup.lua`, `tactics.lua`, `priority_grid.lua`, `hero_panel.lua`.

**Out of scope:** sneaking, the scout role.

**Notes:** `pathfinding.lua` is slow on long paths (`TECHNICAL_DEBT.md`). Search outwards from the hero
once rather than finding a path to each candidate, and not every frame.

**Decisions**
