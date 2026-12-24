# 26. Groups apart

**Goal:** each group explores around its own leader and fights its own fights.

**Done when**

- Each group has its own leader and party in `ExploringParty`: reach, waiting for stragglers and the way
  back all go by the hero's own group. Leaders spread out, by the same crowding cost as party members.
- A hero by themselves goes only after enemies in line of sight of someone in their group, or who are
  attacking someone in it. Once after one, they keep to it while any hero sees it.
- An attack order still takes anyone the squad sees, and what the player is shown does not change.
- Noticing sneakers and where an enemy was last seen stay shared by the whole squad.
- Revive and heal take the hero's own group first, and another group's only within a walk set in config
  (start at 8 tiles). The downed of a group with nobody up count as everyone's. A treat order has no limit.
- One with attack off stays near someone of their own group, if any is up with it on.
- One group's fight leaves another exploring. With one group, everything plays as before.
- Two groups of two, left to themselves, finish a combat incident and a rescue of every difficulty without
  anyone getting stuck. Compare how often they win with one group of four, and give it in the PR.

**Read:** `DESIGN.md` Groups, Exploring, When attacked; `ARCHITECTURE.md` `incident/`.

**Likely files:** `groups.lua`, `exploring_party.lua`, `exploring.lua`, `turns.lua`, `sightings.lua`,
`visibility.lua`, `healing.lua`, `pursuit.lua`, `parts.lua`, a new spec.

**Out of scope:** villains warning each other, orders to a group as such, bigger squads.

**Notes:** `Turns:_act` gives every hero the enemies the squad sees: that is the place to narrow it.
`Visibility` is worked out for the whole team, so who in a group sees an enemy needs `Vision` by member.

**Decisions**
