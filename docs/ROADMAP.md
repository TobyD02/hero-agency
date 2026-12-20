# Roadmap

## MVP

Start a mission, choose a route on the map, play each incident, reach and finish the boss, and see
a score.

Each milestone ends with something runnable, and is one or a few PRs.

| # | Milestone | Done when |
| --- | --- | --- |
| 1 | **Groundwork** | Scenes are renamed, the room shape generation is removed, mouse input reaches scenes, and there is a way to run tests. |
| 2 | **Mission map** | A map with a start and a boss is generated, reachable stops highlight, and clicking one moves there. |
| 3 | **Round trip** | A stop opens a placeholder incident with win and lose buttons, and returning keeps map progress. |
| 4 | **Movement** | One hand-made layout with walls; select a hero, click to move them along a path; pause and slow work. |
| 5 | **Combat** | A squad (one hero or more, up to the incident's maximum) and villains with health; they attack on their own; attack and move orders override; win or lose. |
| 6 | **Health and resupply** | Hero health carries over between incidents, a downed hero stays down until a supply stop revives them, supply stops restore health, and the mission fails if the whole squad goes down. |
| 7 | **Actions** | Clicking an already selected hero offers attack, block and heal, and the hero keeps doing it until changed (`DESIGN.md`, Character actions). |
| 8 | **Config** | Game balance values live in `game/config/` and no magic numbers are left. The game plays as before (below). |
| 9 | **Input** | Scenes respond to named commands, and editing a bindings file remaps them. The controls are as before (below). |
| 10 | **Rescue and score** | Civilians can be rescued, incidents have fail conditions, events produce a score, and the boss finishes the mission with a summary. |

Milestones 6 and 7 don't depend on each other. Milestone 3 comes before any incident gameplay so the whole loop exists early.

### 8. Config

- Plain Lua tables, not JSON.
- `game/config/` holds what you would tune: health, damage, attack interval, speed, sight, heal
  rate, block reduction, healer switch margin, slow-motion speed, squad size and number of map
  floors.
- Looks and layout (colours, spacing, button sizes, sprite numbers) are named constants at the top
  of the file that uses them. Only shared ones go in config.

### 9. Input

- A handler in `core/input/` turns keys and mouse buttons into named commands, such as `select`,
  `toggle_select`, `pause`, `slow` and `cancel`. The game supplies the bindings file.
- Telling a click from a drag moves into the handler.
- The on-screen help is generated from the bindings.
- Nothing for touch or gamepad yet.

### 10. Rescue and score

Two PRs. Timings, points and stats go in `game/config/`.

**Rescue**

- Rescue incidents have civilians. Villains ignore them.
- Saving is what clicking a civilian does. The selected heroes go over and one of them saves for 4
  seconds, shown by a green circle filling up. That hero does not attack. Another order cancels and
  resets the save; taking damage does not.
- A rescue has a 60 second time limit. Anyone not saved when it ends is lost.
- It ends when everyone is saved, time runs out or the squad goes down. It is failed if less than
  half are saved or the squad goes down.
- A finished rescue shows its rating and how many were saved.
- One floor of the mission map is all rescues, so every route has one.

**Score, boss and summary**

- A rescue is rated by civilians saved out of those there were, rounded down: 100% Perfect, 75%
  Great, 50% Fair, 25% Poor (failed), 0% Disaster (failed).
- The mission score is points, earned in every incident: 50 for each villain defeated and 100 for
  each civilian saved (the 100 is a first guess).
- A rescue's rating adds a bonus: 1000 for Perfect, 500 for Great, 250 for Fair, nothing if failed.
- Other incidents have no fail condition beyond the squad going down.
- The incident reports events and a separate scorer turns them into results.
- The boss incident is one much tougher villain and three ordinary ones, on the warehouse layout.
- A summary screen shows mission complete or failed, the points, civilians saved, villains
  defeated, and a button for a new mission. It also appears when the squad goes down.

## Not in the MVP

Management layer, hiring, economy, Hope, relationships, psychology, morality, collateral damage,
line of sight, unique abilities (every hero has the same actions), saving and loading, an in-game
screen for remapping controls, touch and gamepad. Supply stops
only restore health and revive. How layouts are made is decided later.

## After the MVP

Wanted, but not yet ordered or dated.

### Debug tools

Two settings, kept separate and both set in config:

- **Log level**: how much is logged. `debug` is the lowest, then `info`, `warn` and `error`.
- **Debug mode**: whether the game runs with the debug menus and log viewer.

| Part | Done when |
| --- | --- |
| **Logging** | A logger in `core/` is used across the codebase, and the config's log level filters it. |
| **Debug UI** | In debug mode, an immediate-mode UI opens debug menus and shows the logs. |
| **Live tweaking** (maybe) | Values in `game/config/` can be changed from the debug UI while the game runs. |

- Things that happen often in play write `debug` logs. Occasional events write `info`.
- Logging brings a rule in `.claude/rules/lua.md` for which level to use, so new code logs too.
- The logger must work without LÖVE, so that code which logs can still be tested.
- To decide: where logs go (screen, console, file), which immediate-mode library or our own, and
  whether tweaked values are saved. Looks and layout constants at the top of files can't be tweaked
  unless moved into config.
