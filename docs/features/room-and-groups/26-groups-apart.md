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

- The enemies are narrowed for each hero in a new `group_sight.lua`, which `Turns` asks, so every
  action goes by the same list. Fleeing and picking a side to heal from use it too.
- A hero keeps to the enemy they are after however they were moved between groups since, while any
  hero sees it.
- One with attack off and nobody of their group to stay near stays near anyone, as before.
- Leaders keep apart from other leaders only, not from the other groups' followers.
- The downed of a group with nobody up are treated like the healer's own group: no 8 tile limit, and
  no lower place in the order.
- A group's other heroes still count when fleeing to a friend, giving way and saving civilians.
- One who goes down mid-step now finishes it: left between tiles, friends beside them could not reach
  them and stood there for good (this happened with one group too).
- The leader never waits for one still within reach. With a group of two each could wait for the other
  for good, which two-hero squads could already do before this feature.
