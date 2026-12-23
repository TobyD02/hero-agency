# 19. Pursuit

**Goal:** teams share what they see, and losing sight of an enemy is not the end of a chase.

**Done when**

- Each villain team shares sight: once one member sees a hero, all of that team may go for them. Other
  teams do nothing until they see a hero themselves.
- Each team remembers where it last saw an enemy. A character who was after that enemy goes there. On
  arriving, or once it can't be reached, with the enemy still unseen, that memory is dropped.
- Then a villain goes back to patrolling their room, and a hero to their priorities.
- An enemy in sight comes before one only remembered. Seeing the enemy again resumes the chase.
- An attack order or taunt follows the same rule: go to where they were last seen, then it is over.
- Heroes do it too, with attack on.
- A defeated enemy is forgotten.
- The player can tell what is happening: a hero's panel says they are looking for someone.

**Read:** `DESIGN.md` Exploration and stealth (Villains and teams, Sight); `ARCHITECTURE.md` `incident/`.

**Likely files:** a new module for what a team has seen, `visibility.lua`, `targeting.lua`,
`engaging.lua`, `behaviour.lua`, `patrol.lua`, `parts.lua`, `hero_panel.lua`.

**Out of scope:** warning other teams, noise, searching around the last place, explore, stealth.

**Decisions**

- With attack on, another enemy in sight comes before an ordered or taunting one's last seen place.
  The order is kept. With attack off, only the ordered one is followed.
- A chaser has arrived on the tile itself, or beside it with someone else on it.
- What is forgotten is forgotten by the whole team, so one arriving ends everyone's chase of them.
- A move, attack or save order, a priority change or being downed ends a unit's own chase. An enemy
  hit in passing under a move order is not followed afterwards.
- The boss does not patrol, so it stays where it gives up rather than going back.
- Villains heal, buff and follow only their own team.
- A hero's panel reads "Looking for <name>" in place of "Attacking: <ability>".
