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

### Character control

Picking heroes and choosing their action changes, as the current way is awkward.

- An on-screen control sets the selected heroes' action. Clicking a selected hero no longer opens a
  menu.
- Clicking a hero selects only that hero. Shift click adds or removes one, and dragging selects
  several, as now.
- A "select all" command, bound to `a`, selects every hero, or deselects them all if all are already
  selected. It replaces Esc's deselect.
- To decide: where the control goes and how it looks, and what it shows when the selected heroes
  have different actions or none is selected.

`DESIGN.md` (Character actions) describes the current way, so it changes with this.

### Debug tools

An engine feature: it lives in `core/`, and the game only writes logs, supplies the settings and
connects it in `main.lua`. The settings are in `game/config/debug.lua`:

- **Log level**: the lowest level shown. `DEBUG` is the lowest, then `INFO`, `WARNING` and `ERROR`.
- **Debug mode**: whether the game runs with the debug windows.

Each checkpoint is one PR.

| # | Checkpoint | Done when |
| --- | --- | --- |
| 1 | **Logger** (done) | `core/log.lua` records entries with a time, level, message and data, filtered by the config's level, and prints them to the terminal. |
| 2 | **Debug overlay** (done) | In debug mode, `core/debug/` shows a menu bar listing the debug windows, hidden by the backtick key. Input the GUI uses doesn't reach the game. |
| 3 | **Console window** (done) | Logs show with time, coloured level (grey, light blue, orange, red), message and data, with a level dropdown, auto-scroll and clear. |
| 4 | **Game logging** (done) | The codebase logs what it does, and `.claude/rules/lua.md` says which level to use. |
| 5 | **Performance window** (optional) | Shows FPS and memory. |
| - | **Live tweaking** (maybe) | Values in `game/config/` can be changed while the game runs. |

- The GUI is [Slab](https://github.com/flamendless/Slab), in `lib/`, with its events forwarded by us
  rather than hooked by it. It is not loaded outside debug mode.
- A debug window is a title and a draw function registered with the overlay, so the game can add its
  own.
- Things that happen often in play log `DEBUG`. Occasional events log `INFO`.
- The logger works without LÖVE, so that code which logs can still be tested.
- To decide: whether logs also go to a file, and whether tweaked values are saved. Looks and layout
  constants at the top of files can't be tweaked unless moved into config.

### Window resizing and scaling

The window can be resized, and the game scales to fit it. Today it is a fixed 1280 by 720
(`constants.lua`), and screens are laid out from that size.

- Mouse positions have to match what is drawn, at any size.
- To decide: whether the whole picture is scaled, with bars where the shape differs, or screens lay
  themselves out again to use the space. Also whether pixel art only scales by whole numbers, whether
  there is fullscreen, and whether the debug windows scale with the game.
