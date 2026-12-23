# Playtest 1: what someone does when attacked

**Goal:** each character has a reaction to being attacked: **fight back**, **ignore** or **flee**.

**The user decided:** tanks and DPS fight back, healers and scouts flee. Villains fight back, but
their healers ignore it, and no villain flees. The player can change a hero's in the priority grid.
The player's orders (move, attack, save) come before any reaction.

**Done when**

- Being attacked is an enemy's attack on them, whether it hits, misses or is blocked, by someone their
  team can see. Under attack lasts until 3 seconds (config) after the last one.
- **Ignore:** nothing changes, as now.
- **Fight back:** while under attack, they go for whoever attacked them last, ahead of their
  priorities, even with attack off. One already attacking or blocking by their list keeps their
  target. A taunt still decides whom they attack. A civilian they were saving by themselves is left.
- **Flee:** they run to the nearest friend who is up and fighting, or with none, to where they are
  furthest from the enemies they see, by a way that does not pass next to an enemy if there is one.
  On the way they do in passing what they can, as under a move order, but do not attack.
- Fleeing ends once nobody has attacked them for the 3 seconds, or they have been out of enemy sight
  for that long, and at once if they have nowhere better to go. Then they follow their priorities, so
  a healer beside the tank goes back to healing. No jittering between the two: test a healer who is
  attacked, flees and heals again, and a hero who is cornered.
- The grid has an "If hit" column after the actions, a click going through Fight, Ignore and Flee
  (shift click back). It must not cover the hero panels at 1280x720.
- The hero panel says "Fleeing" or "Fighting back". Starting to do either logs at `DEBUG`.
- It is saved with the hero's setup, and a hero saved without one gets their role's.
- `DESIGN.md` (Tactics), `ARCHITECTURE.md` and this feature's `README.md` are updated.

**Likely files:** a new class for who attacked a unit and since when, and one for what is done about
it, `behaviour.lua`, `turns.lua` (it sees every attack), `content/roles.lua`, `config/villains.lua`,
`config/incident.lua`, `priority_grid.lua`, `controls.lua`, `unit_setup.lua`. `unit.lua` (395),
`incident.lua` and `hero_panel.lua` are near the 400 line limit.

**Out of scope:** `exploring.lua`, `visibility.lua`, `incident_scene.lua` and a minimap, which another
worker has. New balance numbers beyond the 3 seconds.

**Decisions**

- A taunted unit does not flee: a taunt is a compulsion, as it is for one fighting back.
- There is no separate timer for being out of enemy sight: an attacker is next to them, so 3 seconds
  unseen can't come before 3 seconds without an attack.
- "Furthest from the enemies" counts no further than sight range, so nobody crosses the map.
- "Nowhere better" means no fighting friend to get to and no tile a tile further from the enemies.
  Once so, they don't flee again until attacked again, which is what stops the turning back and forth.
- A fighting friend is one attacking, blocking or using support.
- Fighting back still uses a taunt or buff that is ready, which takes only a moment.
- The panel says "Fighting back" only when the reaction changes what they do.
- The reaction is kept in `Tactics`, and who attacked whom in `Effects`, to leave `unit.lua` alone.
