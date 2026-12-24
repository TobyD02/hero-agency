# 21. Stealth

**Goal:** characters can go unnoticed, and there is a scout role made for it.

**Done when**

- Stealth (mostly Dexterity) and perception (Wisdom) are derived for everyone, count buffs, and show on
  the hero sheet and hero screen.
- Sneak is a new kind of ability. Everyone has a weak basic one, existing saves included, and one or two
  better ones can be rolled or offered. It costs Stamina, or Focus for the better ones, lasts a time,
  raises stealth by its power and slows walking.
- Sneak is an action in the grid with its own ability in use. It has something to do while the
  character is neither sneaking nor in an enemy's sight. It takes a moment, as support does.
- Someone not sneaking is noticed at once in line of sight. Against someone sneaking, each enemy rolls
  as `DESIGN.md` says, more likely to notice from closer. Intervals and chances are in config.
- An unnoticed character is not targeted by that team, or, for a villain, not shown to the player.
- Being noticed gives them away to that whole team, and attacking to every team in line of sight, until
  they have been out of its sight for a few seconds.
- Scout is a role, suggested by its stats and sneak abilities: sneak and explore high, fighting low.
  Others start with sneak off. Villains can be scouts, in teams of three or more, without explore.
- The player can tell which heroes are sneaking and which have been noticed, and the log says when
  someone is noticed.

**Read:** `DESIGN.md` Exploration and stealth (Stealth and perception), Abilities and priorities, Roles;
`ARCHITECTURE.md` `people/`, `incident/`; `CAMPAIGN.md` Starting values.

**Likely files:** new modules in `game/incident/` for sneaking and noticing and in `game/people/` for the
two skills, `content/abilities.lua`, `tactics.lua`, `roles.lua`, `config/people.lua`, `loadout.lua`,
`attributes.lua`, `effects.lua`, `hero_panel.lua`, `hero_sheet.lua`, `incident_view.lua`, `ability_text.lua`.

**Out of scope:** scouting a mission before it starts, noise, facing, bonus damage from hiding.

**Decisions**

- Stealth is three quarters Dexterity and a quarter Intelligence, so that it is "mostly" Dexterity.
- The better sneaks are Shadow walk and Vanish. None is made stronger by a stat.
- A scout needs a better sneak than the basic one, as a healer needs better than first aid.
- One who is sneaking unnoticed does not attack in passing, which would give them away unasked.
- One blocked by an enemy they have not noticed waits, rather than attacking someone unseen.
- Sneak sits left of block in the grid, so it goes first of those on its number.
- Sneaking is not renewed until it has worn off and no enemy is looking, as the brief says.
- The villain mix is DPS, DPS, tank, scout, healer: scouts come only in teams of four or more, so
  that teams of three keep their tank.
- A Wisdom buff is still only given to those with an ability that goes by it, though it raises
  perception too.
- Attacking gives away anyone who attacks, and the log then also says they were noticed.
- Hero panels are wider, so that eight icons stay readable.
- Exploring is not changed to keep away from enemies, so a scout can walk close to them.
