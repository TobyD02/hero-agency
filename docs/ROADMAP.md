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

## Not in the MVP

Management layer, hiring, economy, Hope, relationships, psychology, morality, collateral damage,
line of sight, unique abilities (every hero has the same actions), saving and loading, an in-game
screen for remapping controls, touch and gamepad. Supply stops
only restore health and revive. How layouts are made is decided later.
