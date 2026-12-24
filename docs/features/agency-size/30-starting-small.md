# 30. Starting small

**Goal:** a campaign starts with one hero, who can manage the first calls alone.

**Done when**

- A new campaign has one hero. The money it starts with still covers a first hire.
- The size of a mission goes by the agency's size as well as the call's difficulty (`config/mission.lua`). In
  the bedroom, a difficulty 1 incident has one or two villains, and no more rooms than now. Every other
  pairing plays as before.
- In simulation, one new hero as generated, at full health and left on Auto, wins at least 3 in 4 of the
  bedroom's combat calls and as many of its rescues, over 200 or more of each. Look also at the weakest
  heroes, such as those with healer or scout stats, and say in the PR how they do. If the first hero can
  be hopeless, choose them from those generated so that they are not.
- Two new heroes win more often still.
- One hero alone plays properly: exploring, finding the last villain, saving with villains about, sneaking,
  the hero panel and the grid.
- An older save keeps the team it has.

**Read:** `DESIGN.md` Headquarters and size, Characters, Exploration and stealth; `CAMPAIGN.md` Calls;
`ARCHITECTURE.md` on `incident/`, `mission_flow.lua`.

**Likely files:** `config/campaign.lua`, `config/mission.lua`, `mission_plan.lua`, `main.lua`, `campaign.lua`,
`game/incident/teams.lua`, specs that assume two heroes.

**Out of scope:** changing how strong heroes or villains are, a tutorial, difficulties 2 and up.

**Decisions**
