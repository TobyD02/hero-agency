# Playtest 1: a debug window for the campaign

**Goal:** a campaign can be put into any state worth testing, without playing to it.

**Done when**

- In debug mode the menu bar lists a **Campaign** window beside Console and Performance. It shows
  money, Hope, Chaos and how many of the team are injured.
- Buttons: add money (100 and 1000), recover everyone (no injuries, full health), Hope and Chaos up
  and down by 10 (kept within their limits), and add a hero to the team for free.
- Each takes effect at once on the agency screen and is saved. Each logs at `INFO`.
- Hope lowered to 0 ends the campaign as it does in play, without an error.
- During a mission the buttons change the campaign only, not the incident. Say so in the window, and
  make sure finishing the mission afterwards works.
- What the buttons do is plain methods, tested without LÖVE or Slab. Nothing of it loads outside
  debug mode. The rules stay in `Standings`, `Roster` and `Condition` rather than being repeated.
- `README.md` or `ARCHITECTURE.md`, whichever describes the debug windows, mentions it.

**Read:** `ROADMAP.md` (Debug tools), `ARCHITECTURE.md` on the overlay, `addDebugOverlay` in `main.lua`.

**Likely files:** a new `game/debug/campaign_window.lua` and its spec, `main.lua` (319 of 400 lines),
`campaign/standings.lua`, `campaign/roster.lua`, `people/condition.lua`.

**Out of scope:** several saves, changing `game/config/` while running, anything in `game/incident/`,
which another worker has.

**Decisions**

- "Recover everyone" includes those for hire, so a hero dismissed while hurt is rehired fit.
- "Add a free hero" makes a new level 1 person, rather than taking one from those for hire. Their wage is paid as usual.
- Money can only be added.
- The team and team-picking screens show a change when next opened; the agency screen shows it at once.
- Raising Hope on the game over screen is saved, but "new campaign" there still replaces it: restart the game to carry on.
