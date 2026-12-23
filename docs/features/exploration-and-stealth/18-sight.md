# 18. Sight

**Goal:** line of sight replaces revealed rooms.

**Done when**

- Anyone sees a tile or person within the sight range in config (10 tiles, straight-line distance)
  with no wall between. The check is symmetric: if A sees B, B sees A.
- The heroes share sight. Tiles any of them has seen are discovered, and their walls and floor stay
  shown: bright while in sight now, dimmed otherwise. Undiscovered tiles are not drawn. Walls beside seen
  floor are drawn, with no gaps.
- Villains are drawn, clicked and chosen by heroes only while a hero sees them. Civilians stay shown
  and can be chosen once seen.
- Villains act from the start, seen or not, and choose only heroes they see themselves. For now either
  side gives up a target as soon as it is out of sight, orders and taunts included.
- Heroes act by themselves only on discovered tiles. Friends can always be found, in sight or not.
- A move order to an undiscovered tile is refused, and no path or refusal gives away what is undiscovered.
- Glimpsed and revealed rooms are gone. Rooms still serve for patrols.
- Hit effects and log lines about things out of sight don't show where unseen villains are.
- With 4 heroes and 12 villains the frame rate is as before: work is redone only as people change tile.

**Read:** `DESIGN.md` Exploration and stealth (Sight), Incident; `ARCHITECTURE.md` `incident/`.

**Likely files:** a line of sight function in `core/math/`, `game/incident/visibility.lua` and those
that take it (`parts.lua`, `targeting.lua`, `engaging.lua`, `taunting.lua`, `buffing.lua`, `rescuing.lua`,
`picker.lua`), `incident.lua`, `orders.lua`, `incident_view.lua`, `layout.lua`, `config/`.

**Out of scope:** villains sharing sight, going to where someone was last seen (19), explore (20),
stealth (21).

**Notes:** `sight` in `config/characters.lua` is walking distance for choosing targets, and infinite for
heroes. Keep how far someone walks apart from how far they see. Design so that each team can later
have its own sight (19) and a seen person can go unnoticed (21), without building either.

**Decisions**

- How far a villain walks to a target stays at 7 tiles (`seek`, renamed from `sight`), less than the
  10 it sees, so one may watch a hero further off than that without coming.
- A sight line through the point where four tiles meet passes one wall corner, but not two.
- Tiles a sight line crosses are discovered too, so that there is a way to all that has been seen.
- A move order to where an unseen villain stands is taken, and stops a tile short once they are seen.
- A taunt only catches enemies who can see the taunter.
- Log lines and hit effects are left out if anyone in them is out of the heroes' sight. Sounds are not.
- Teams are placed by sight alone: the 7 tiles of walking from the start no longer counts.
- Visibility takes a team's members, so Pursuit can make one for each villain team.
