# 17. Villain teams

**Goal:** villains are generated people, in teams placed and patrolling together, at about the squad's
level.

**Done when**

- Every villain, the boss included, is a `Person` played through a derived profile, by the same rules
  as a hero. The fixed villain numbers in `config/characters.lua` are gone.
- A villain's level is the rounded average level of the squad, plus -1, 0 or 1 at random, kept within
  1 and the most. Their levels' stat points are spent and abilities gained without a player.
- At level 1 they are about as tough as now (about 50 health, 5 damage, 7% to avoid), by lower
  starting numbers in config, and have few extra abilities. The boss stays about as tough against a
  level 1 squad as now, and grows with level.
- Villains come in teams of 1 to 5, one team to a room, standing near each other. The start room and
  the boss's room have none. An incident has no more than `maxVillains`, and harder calls still have more.
- Teams of one or two are all DPS, as is the boss. Bigger ones mix roles.
- A team strolls about its room together. The boss stays put.
- The same seed and squad level give the same villains. Names differ from each other and the squad's,
  show in the log, and under the villains as heroes' do.
- Villains still never revive or save, and still pick easy prey.

**Read:** `DESIGN.md` Exploration and stealth (Villains and teams), Roles; `ARCHITECTURE.md` `people/`,
`incident/`, Randomness; `CAMPAIGN.md` Starting values.

**Likely files:** `game/people/generator.lua`, `profile.lua`, `growth.lua`, `game/incident/cast.lua`,
`generator.lua`, `patrol.lua`, `patrol_state.lua`, `incident_view.lua`, `game/scenes/incident_scene.lua`,
`game/config/`.

**Out of scope:** sight, sharing what a team sees, saving villains, civilians as people, experience by
level.

**Notes:** `incident.lua` is 398 lines of the 400 allowed. Delete the villain half of the matching line
in `TECHNICAL_DEBT.md`.

**Decisions**

- A team's villains are as many as the layout's villain places, up to `maxVillains`, so each difficulty has about as many as before.
- Villains' strikes cool down like heroes' (0.8 s, was 1 s), with lower Strength, so about 4.2 damage rather than 5.
- Their low stats give them less Stamina than before, so in a long fight a villain strikes less often.
- Stats at level 1 are by role, with 2 points at random: about 9% to avoid (tank 10.5%, healer 7.5%).
- Villains have the four basic abilities, and only the healer has others at level 1.
- The boss is a generated DPS with multiplied health and Stamina and added damage and avoidance (`config/villains.lua`).
- Villains go by first name, as heroes do, and it is written in a reddish colour. No "boss" or role in the label or log.
- First names differ from the squad's, not from those of heroes left at home or for hire.
- A team moves off once every member has arrived or been shut out, so one away fighting keeps the rest waiting.
