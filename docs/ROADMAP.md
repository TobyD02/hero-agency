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
| 7 | **Modes** | Clicking an already selected hero offers attack, block and heal, and the hero behaves that way until changed (`DESIGN.md`, Character modes). |
| 8 | **Rescue and score** | Civilians can be rescued, incidents have fail conditions, events produce a score, and the boss finishes the mission with a summary. |

Milestones 6 and 7 don't depend on each other. Milestone 3 comes before any incident gameplay so the whole loop exists early.

## Not in the MVP

Management layer, hiring, economy, Hope, relationships, psychology, morality, collateral damage,
line of sight, unique abilities (modes are the same for every hero), saving and loading. Supply stops
only restore health and revive. How layouts are made is decided later.
