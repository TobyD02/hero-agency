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
- The boss incident is one much tougher villain and three ordinary ones.
- A summary screen shows mission complete or failed, the points, civilians saved, villains
  defeated, and a button for a new mission. It also appears when the squad goes down.

## Not in the MVP

Management layer, hiring, economy, Hope, relationships, psychology, morality, collateral damage,
line of sight, unique abilities (every hero has the same actions), saving and loading, an in-game
screen for remapping controls, touch and gamepad. Supply stops
only restore health and revive. How layouts are made is decided later.

## Long-term direction

A hobby project with no deadlines, which may grow into a product. The aim is a basic game loop that
includes the agency, without making later changes of mind expensive. Placeholder art until it is
worth making a product.

### Next

1. **Coding standards** (done): `.claude/rules/architecture.md`.
2. **Refactoring** (done): split `Incident` by job, with the game playing the same.
3. **Audio** (done): sound and music in `core/`, for use in any project.

### Draft, not yet worked through

| Phase | Ends with |
| --- | --- |
| Strategy | A written design for the agency loop and the decisions below |
| Persistence | Individual heroes, saved between sessions |
| Basic agency | Hire, pick a squad and mission, get paid, repeat |
| Depth | Abilities, villain types, difficulty |
| Consequences | Hope, relationships, collateral damage |
| Product, if wanted | Art, tutorial, packaging |

Costly to change later, so to be decided before the agency is built:

- **Character model**: who a hero is, their stats, abilities and history.
- **Campaign state**: what persists, as plain data with stable IDs.
- **The loop**: what the agency gives a mission, and what comes back.
- **Random seeds**: so that bugs can be reproduced and saves stay consistent.

## After the MVP

Wanted, but not yet ordered or dated, apart from Next above.

### Character control (done)

Heroes' actions are set from a bar at the bottom of the screen or with 1, 2 and 3, and `a` selects or
deselects every hero, in place of Esc. See `DESIGN.md` (Character actions).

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
| 5 | **Performance window** (done) | Shows FPS and memory. |
| - | **Live tweaking** (maybe) | Values in `game/config/` can be changed while the game runs. |

- The GUI is [Slab](https://github.com/flamendless/Slab), in `lib/`, with its events forwarded by us
  rather than hooked by it. It is not loaded outside debug mode.
- A debug window is a title and a draw function registered with the overlay, so the game can add its
  own.
- Things that happen often in play log `DEBUG`. Occasional events log `INFO`.
- The logger works without LÖVE, so that code which logs can still be tested.
- To decide: whether logs also go to a file, and whether tweaked values are saved. Looks and layout
  constants at the top of files can't be tweaked unless moved into config.

### Window resizing and scaling (done)

The window can be resized or made fullscreen. A camera zooms the world so that 1280 by 720 of it
fits, showing more where the shape differs. Text and controls stay at the window's edges and never
shrink. The debug windows are not scaled.

### Incident generation

More depth to incidents, which all use one hand-made layout now.

Each milestone is one PR, with a commit for each step in it.

| # | Milestone | Done when |
| --- | --- | --- |
| 1 | **Panning camera** (done) | The arrow keys and dragging with the middle or right button pan an incident, a button returns to the selected heroes, and a layout bigger than the window can be played. |
| 2 | **Rooms** (done) | Rooms are written by hand and joined at their doorways into one layout, with unused doorways walled up. Every incident plays on a fixed arrangement of several shapes, and the warehouse is removed. |
| 3 | **Generation** (done) | Each incident gets a random arrangement, for every stop type, and there are enough rooms for them to feel different. |
| 4 | **Hidden rooms** (done) | A room is hidden until a hero has entered it, as a kind of fog of war. |
| 5 | **Patrols** (done) | Villains move about their own room until a hero comes near, rather than standing still. |

**Rooms**

- A room covers one or more cells of a grid, all the same size (about 12 by 10 tiles), and can be
  any shape inside them: small, square, long or L-shaped.
- A doorway can only be in the middle of a cell's outer edge, so any two rooms line up. A small room
  has a passage out to the edge of its cell.
- New sets of rooms can give other settings, such as streets, skyscrapers or wilderness.
- Each room has its own stats, kept with it: the time it allows, and later a difficulty score. Its
  number of villains is the number of villain places drawn in it, not a separate value.

**Generation**

- 3 to 6 rooms in a branching tree. The generator starts with the start room, then adds rooms at
  free doorways where they don't overlap.
- Heroes start at one end, and the boss is in the room furthest from them. Doorways are open, and
  villains wait until a hero comes near.
- Stop types share the generator. The type decides what goes in, such as civilians or the boss.
- Rooms carry their own villain and civilian places, and every villain place is filled. The boss
  incident has the boss and the other rooms' villains.
- A rescue's time limit is its rooms' times added together, in place of the fixed 60 seconds.
- Start rooms are their own set, with 8 hero places (`DESIGN.md`, Incident).

**Hidden rooms**

- The walls and floor of a room next to an entered one show dimmed, without who is in it.
- A room stays shown once a hero has entered it.
- Villains in a hidden room wait, and heroes don't go after them by themselves, so only the player's
  orders explore.

**Patrols**

- A villain walks to a random floor tile of its own room, slower than it chases, rests, and picks
  another. It only does so in a revealed room.
- A patrolling villain goes after a hero it sees, as now, and goes back to its room once it has lost
  them.
- The boss does not patrol.

### Combat timer

Something that encourages the player to finish a combat incident quickly, such as a timer that counts
up rather than down. A rescue keeps its time limit. To look into once generation has started.

- To decide: whether a timer is the right incentive, and what being quick is worth.

### Incident difficulty

A stop has a difficulty, and harder ones give higher rewards. It is its rooms' difficulty scores
added together, and the stop type may add to it (a rescue is harder).

### Telling sides apart

Heroes, villains and civilians can be told apart at a glance in an incident: green for heroes,
yellow for civilians and red for villains.

- To decide: how it is shown, such as an outline or tint by a shader.

### Visual upgrades

The game looks more exciting.

- Asset packs replace the placeholder sprites, and the shapes drawn with `love.graphics`
  (`TECHNICAL_DEBT.md`).
- Effects such as particles and camera shake.
- To decide: which asset packs, what art style, and which events get effects.
