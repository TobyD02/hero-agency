# Playtest 1: sneaking without a priority, and new defaults

**Goal:** sneaking is something those with a sneak ability do by themselves while going about, not an
action the player ranks. And a team no longer stops fighting because one hero goes down.

**Done when**

Sneaking
- `basic_sneak` is gone: from the basics, content, tests and docs. Only those with Shadow walk or
  Vanish can sneak. A saved campaign that has it in `abilities` or `setup` still loads, without it.
  The user's own save does, so test this through `Campaign.restore`.
- Sneak is no longer an action: no column in the priority grid, no entry in priorities. A saved
  `sneak` priority is ignored.
- A unit with a sneak ability starts sneaking by itself when it is exploring, on its way to save,
  under a move order or patrolling, if it is not sneaking, no enemy is watching and it can pay. It
  does not start one to attack, treat a friend or stand still. Starting interrupts nothing.
- Noticing, being given away and hiding again are unchanged. Exploring does not steer round enemies:
  the user decided that sneaking is itself the avoiding.
- The Scout role is still suggested by a sneak ability, and still explores ahead of fighting.

Defaults (`content/roles.lua`)
- DPS: save 1, attack 2, revive 3, heal 3, explore 4. Tank: support 1, save 1, block 2, attack 2,
  revive 3, heal 3, explore 4. Healer unchanged. Scout unchanged but for sneak.
- So with an enemy in sight only healers and scouts go to a downed friend, and with none in sight
  anyone does. Test both, with a fighter whose attack is cooling down or who lacks Stamina too.
- A saved hero whose revive, heal, block, attack and save are exactly their role's old defaults gets
  the new ones, once. One the player changed is left alone.

**Read:** `DESIGN.md` (Tactics, the role table; Stealth and perception), `CAMPAIGN.md` on sneaking.

**Likely files:** `content/abilities.lua`, `content/tactics.lua`, `content/roles.lua`,
`config/people.lua`, `incident/sneaking.lua`, `behaviour.lua`, `unit_setup.lua`, `people/growth.lua`.
`unit.lua`, `incident.lua`, `hero_panel.lua` and `incident_view.lua` are near the 400 line limit.

**Out of scope:** what someone does when attacked, which comes next. The agency and the debug windows,
which another worker has.

**Decisions**

- DPS with a buff has support at 2, not 3, to stay level with attack. At 3 it would never buff with an enemy in sight.
- A saved DPS given the new priorities has support at 3 moved to 2 with them.
- The role that decides which former defaults a saved hero is compared with is the one suggested on loading.
- "Once" is marked by `revised` in the saved setup, replacing the `sneaks` flag.
- A villain with a sneak ability does the same, so it sneaks while patrolling and no longer while standing still.
- A supporting hero with attack off who is following a friend does not start sneaking.
