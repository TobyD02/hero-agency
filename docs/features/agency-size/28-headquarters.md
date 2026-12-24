# 28. Headquarters

**Goal:** the agency can move to a bigger building, and its size decides how hard the calls are.

**Done when**

- The Headquarters screen shows the building, how many upgrade levels the next one needs and how many
  there are, its cost and time, and that harder calls come with it. Moving is a job like an upgrade.
- A finished move raises the size by one, which raises the most level of each upgrade.
- `config/agency.lua` gives, for each size, how often each difficulty comes up, calm and chaotic. Up to the
  size, Chaos favours the harder. Beyond it, all together are at most 2 in 100, whatever the Chaos, and
  mostly one step beyond.
- A call beyond the size is marked so in its own data when it arrives, and stays so if the agency then
  moves. Its details say it is beyond the agency and costs nothing to ignore. Ignored, it changes neither
  Hope nor Chaos. Failed, it costs as usual. Neither way does it come back.
- Any other call comes back one harder, but never beyond the size: at the most, just as hard again.
- An older save, with no building, gets the smallest one whose full quarters hold its team, with
  quarters at the level that takes and the other upgrades one level below the building's size.
- The Standings panel names the building. The debug Campaign window can finish the job under way and move
  up a building at once.
- A test makes many calls at each size, at no Chaos and the most, and checks the shares.

**Starting numbers:** moving to sizes 2 to 5 costs 1000, 4000, 10000 and 25000, takes 1, 2, 3 and 5 days, and
needs 3, 6, 9 and 12 upgrade levels.

**Read:** `DESIGN.md` Headquarters and size, Time and calls; `CAMPAIGN.md` Calls; `ARCHITECTURE.md` on `agency/`.

**Likely files:** `headquarters.lua`, `headquarters_scene.lua`, `config/headquarters.lua`, `config/agency.lua`,
`call_generator.lua`, `agency.lua`, `campaign.lua`, `call_details.lua`, `standings_panel.lua`, `campaign_window.lua`.

**Out of scope:** new maps (29), the size of incidents (30), how often calls come at each size (31), other
agencies.

**Decisions**

- The shares are in 1000s. Beyond the size they run from 15 to 20 in 1000.
- A comeback's limit is the size when the first call is dealt with, not when it returns.
- A move needs its upgrade levels finished: one still being built does not count.
- An older save's building is never below what its quarters need, so a team of 7 to 9 gets the station.
- A team of more than 16 gets the skyscraper with full quarters, and keeps everyone.
- A save opened since milestone 27 has a building already, so it keeps size 1.
- The debug "Move up a building" costs nothing and needs no upgrades. It finishes a move under way instead of adding one.
- The box of a call beyond the agency is two lines taller. The map shows no mark for it.
- The job under way reads "Under way:", as "Building:" now names the headquarters.
