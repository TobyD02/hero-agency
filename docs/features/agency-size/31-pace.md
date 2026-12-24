# 31. Pace

**Goal:** a campaign keeps growing, neither stuck for money nor rushing to the top.

**Done when**

- `scripts/simulate_campaign.lua` plays campaigns without LÖVE, through the real campaign code: a simple
  player answers calls, hires, upgrades and moves as soon as it can. Missions are won by a chance for
  each difficulty, squad size and level, measured from simulated incidents and kept in the script.
- It prints, for each size: days and missions spent there, money, team, level, Hope, Chaos and calls missed.
- Over 100 campaigns or more, with a player who takes what suits their team:
  - the first hire comes within 5 missions, and the move to the office after 8 to 15
  - each later building takes 10 to 20 missions, so the skyscraper comes after roughly 50 to 80
  - Hope runs out in fewer than 1 in 10, and no campaign gets stuck without the money to go on
  - calls arrive often enough at every size that there is one to answer most of the time
- To get there, change costs, times, pay, wages, starting money, the change in Hope and Chaos, and how
  often calls come, which may now go by size. All of it is in `game/config/`.
- The PR gives the table before and after. `CAMPAIGN.md` has the new numbers, and says how to run the script.

**Read:** `CAMPAIGN.md` Starting values; `DESIGN.md` Headquarters and size, Money, Hope and Chaos.

**Likely files:** `game/config/headquarters.lua`, `agency.lua`, `stakes.lua`, `team.lua`; the new script.

**Out of scope:** the numbers of abilities, people and villains, which are for Tuning (32). If no numbers in
scope meet a target, say which and why rather than bending others.

**Decisions**
