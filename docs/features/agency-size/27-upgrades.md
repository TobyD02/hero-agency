# 27. Upgrades

**Goal:** the agency has four upgrades that cost money and time, and each does what it says.

**Done when**

- The player's organisation saves its building (1 for now, always), the level of each upgrade and the job
  under way. A save without them loads at building 1 and level 0, with no change of `saveVersion`.
- An upgrade goes up one level at a time, to the building's size at most. It is refused without the
  money, at the most level, or with a job under way. The money goes at the start.
- The job is an event on the agency's schedule. When due it raises the level, gives a notice and pauses
  the clock. It survives saving and loading.
- Quarters limit hiring. The For hire tab shows how many of how many places are taken and why hiring is
  off. Dismissing still works, and the debug window's free hero ignores the limit.
- The infirmary shortens injuries from then on, and speeds up health coming back. Finishing it makes
  nobody's health jump: what they have is worked out at the old rate up to that moment.
- The training room raises the experience a mission gives, and the summary shows the raised number.
- The radio makes new calls last longer and raises how many can be open. Open calls keep their time.
- A Headquarters screen, from a button in the Management panel, lists each upgrade with its level, what
  it does now and at the next level, its cost and time, and a button, or why it can't be had. The job
  under way shows there and in the Management panel, with the time left.
- Costs, times and effects are in a new `game/config/headquarters.lua`, by level.

**Starting numbers**, levels 0 to 5: quarters 2, 4, 6, 9, 12, 16 heroes; infirmary 12% off the times a
level; training 10% more a level; radio 15% longer a level and 4 to 9 open. Levels 1 to 5 cost 200, 600,
1500, 3000 and 6000, and take 8, 16, 24, 48 and 72 hours.

**Read:** `DESIGN.md` Headquarters and size, The agency screen, The team; `CAMPAIGN.md` Saved data, Starting
values; `ARCHITECTURE.md` Game, on `campaign/` and `agency/`.

**Likely files:** a new `game/campaign/headquarters.lua` (rules, tested) and `game/scenes/headquarters_scene.lua`;
`campaign.lua`, `roster.lua`, `condition.lua`, `agency.lua`, `event_kinds.lua`, `call_generator.lua`,
`clock_bar.lua`, `management_panel.lua`, `team_scene.lua`, `main.lua`.

**Out of scope:** moving building (28), tuning the numbers (31), cancelling a job, training between missions.

**Decisions**

- A new campaign still has two heroes, which fills level 0 Quarters, so nothing can be hired until they are upgraded.
- The building's limit is shown apart from the last level: "At the most for this building".
- Each upgrade has its own costs and hours in the config, though they are the same for now.
- The effects are whole percentages, and the screen words them as such ("Missions give 110% experience").
- The infirmary shortens only injuries got after it is finished, and leaves those under way.
- Calls already open above the radio's limit stay; no more come in until there is room.
- Upgrading takes one press, with no "Sure?", though it can't be called off.
- Upgrade names and wording are in `game/content/upgrades.lua`, beside the numbers in the config.
