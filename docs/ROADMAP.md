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

### The plan

In order, with no dates. Each milestone is one PR and leaves the game playable. Several make a
feature, which is one PR into `main`, planned in `docs/features/`. `DESIGN.md` says what is wanted,
and `CAMPAIGN.md` how it is built and what numbers it starts with.

**Phase 1, Strategy** (done): the written design.

**Phase 2, Heroes**

| # | Milestone | Done when |
| --- | --- | --- |
| 1 | **Seeds** (done) | All generation uses `core/random.lua`, and a seed gives the same map and layouts every time. |
| 2 | **People** (done) | Heroes are generated with names and six stats, incidents play them from profiles, and the two heroes can be told apart and their stats read. |
| 3 | **Abilities** (done) | Attack, block and heal are abilities in data. A hero has the basic strike and one other, and can only do what those allow. |
| - | **Game log** (done) | An incident shows a log of what happens, naming who did what to whom, with which ability and how much it did, such as "Toby used Punch on villain 3 for 12". Hits, misses, blocks and healing also show on the characters. |
| 4 | **Priorities** (done) | The action bar is a priority bar (fight, support, objective). Every hero has the three basic abilities and 1 to 3 others, uses the active one for the priority (to fight, an attack or a block), which the player chooses, and picks targets to suit. |
| - | **Ability resource** (done) | Abilities cost Focus, which builds back, and heroes have a bar for it. |
| - | **Hero panel** (done) | Each hero has a panel with a portrait, health and resource bars and icons for their abilities, with tooltips, in place of the ability picker (`DESIGN.md`, Hero panel). |
| 5 | **Saving** (done) | The heroes are in a campaign state that is saved, belonging to the player's organisation, and are the same after quitting. |

**Phase 3, Agency**: ends with the whole loop, from a solo hero to a team.

| # | Milestone | Done when |
| --- | --- | --- |
| 6 | **Clock and calls** (done) | An agency screen has a clock that pauses and fast-forwards, and calls that arrive and expire, as dots on a map. They have no effect yet, and the clock and calls are saved. Standings and management panels are mocked (below). |
| 7 | **Answering calls** (done) | Choosing a call plays its mission, sized by difficulty. |
| 8 | **Stakes** (done) | Hope, Chaos and money change with results and ignored calls, calls come more often as Chaos rises, the downed are injured, calls escalate, and no Hope ends the game. |
| 9 | **Team** (done) | Heroes can be hired, are paid wages, and are picked for each mission. |
| 10 | **Growth** (done) | Heroes gain experience and levels, the player spends stat points, and milestones offer abilities. |
| 11 | **Priority list** (done) | Characters act by a list of actions (revive, heal, block, attack, save), each with its chosen ability. The bar sets ready-made lists for fight, support and objective, and the game plays the same. |
| 12 | **Priority grid** (done) | A grid of heroes and actions, set from 1 to 4 or off, replaces the bar, and can be changed in a slowed or paused incident. Block and attack on the same number take turns. |
| 13 | **Targeting and taunt** (done) | Villains act by a list too and choose whom to attack by more than distance. Everyone has a basic taunt, and there are stronger ones. A character going to treat a friend picks the side away from the attackers. |
| 14 | **Roles** (done) | Tank, DPS and healer set a character's default list from their stats and abilities. Villain types use them. |
| 15 | **Buffs** (done) | Abilities that raise a friend's stat for a time, used by the support action, and healers buff those without one. |
| 16 | **Cooldowns** (done) | Every ability has a cooldown, in place of the time between attacks, and its icon on the hero panel greys out and is uncovered in a circular sweep. |
| 17 | **Villain teams** (done) | Villains are generated with names, stats and abilities much as heroes are, and arrive in teams of 1 to 5, at about the squad's level. |
| 18 | **Sight** (done) | Everyone sees by line of sight. Tiles are discovered rather than rooms entered, and people out of sight are not shown or targeted. |
| 19 | **Pursuit** (done) | A villain team shares what it sees, and a character goes to where an enemy was last seen before giving up. |
| 20 | **Explore** (done) | Explore is an action in the priority grid, and a character taking it goes to uncover more of the layout. |
| 21 | **Stealth** (done) | Stealth and perception are derived from stats for everyone, sneaking is an ability, and there is a scout role. |
| 22 | **Bigger rooms** (done) | Rooms are about 1.5 times the size, with doorways and passages 4 tiles wide, and rescue times to match. |
| 23 | **Giving way** (done) | Friends step aside and swap places so nobody is stuck behind one with nothing to do, and a crowded fight costs little to find paths in. |
| 24 | **Telling sides apart** (done) | Heroes, civilians and villains have outlines of their own colour. |
| 25 | **Groups** (done) | The player splits the squad into groups by dragging portraits, chooses who leads each and selects one with a number key, and they are remembered. |
| 26 | **Groups apart** (done) | Each group explores around its own leader and fights its own fights. |
| 27 | **Upgrades** (done) | The agency has quarters, an infirmary, a training room and a dispatch radio, which take money and time to upgrade and do what they say. |
| 28 | **Headquarters** (done) | With enough upgrades the agency can move to a bigger building, and its size decides how hard the calls are. |
| 29 | **Area maps** (done) | Each size has its own map, which looks its scale, from a few streets to a country. |
| 30 | **Starting small** (done) | A campaign starts with one hero, and the first incidents are small enough for them. |
| 31 | **Pace** | Costs, pay and calls at each size make a campaign that keeps growing, checked by simulating campaigns. |
| 32 | **Tuning** | A campaign has been played through and the numbers adjusted. |

**Mocked in milestone 6**, to fill in later:

- The standings panel: it shows Hope, Chaos, money and injuries; other agencies come in Phase 5.
- The management panel: hiring, upgrades and moving are built; training and scouting come in Phase 6.

**Later phases**, each broken into milestones like these when the one before it is done.

| Phase | Holds | To decide first |
| --- | --- | --- |
| 4. Depth | Traits, panic, more abilities (ranged among them), buffs more specific than a stat, more villain types, combat timer | Which traits and abilities, and whether ranged needs line of sight |
| 5. Consequences | Other organisations acting for themselves, relationships, leaving the agency, death and capture, villains with histories, collateral damage, master plans | What moves a relationship, what organisations do, and how a master plan plays |
| 6. Growing the agency | Training between missions, more facilities, scouting, several teams | What more each size of area adds |
| 7. Product, if wanted | Art, tutorial, packaging | Art style and asset packs |

## After the MVP

Wanted, but not yet ordered or dated, apart from Next above.

### Ability resource (done)

It is now two, Stamina and Focus (below).

- Their bars show for heroes only. Costs show in the hero panel tooltips.

### Stamina and Focus (done)

Physical abilities take Stamina and specialist ones Focus. Health carries between missions, and Focus
only between a mission's incidents (`DESIGN.md`, Abilities and priorities). Its numbers are in `CAMPAIGN.md`, to be tuned.

### Tuning

Milestone 32, a feature of its own. Difficulty 3 and up can hardly be won on Auto, and less so as heroes level up,
though villains match their level.

- Whole missions won by four heroes on Auto, from 13 to 50 of each, with points spent as advised:

| Difficulty | Level 1 | 4 or 5 | 8 | 12 | 16 | 20 |
| --- | --- | --- | --- | --- | --- | --- |
| 2 | 95% | 86% | 55% | 57% | | |
| 3 | 38% | 47% | 22% | 14% | 12% | |
| 4 | | 25% | 9% | 8% | 7% | 0% |
| 5 | | 11% | 0% | 3% | 0% | 0% |

- Proposed, not decided: villains gain less from a level, and difficulties 3 to 5 have fewer villains or
  stops, for about 70%, 55% and 40% with four well-levelled heroes on Auto.
- A lone first hero with Haymaker wins only about two in three of the first calls.

### Missions sized to the agency

Milestones 27 to 31 of the plan (`DESIGN.md`, Headquarters and size). The size and difficulty of
missions grow with the agency, whose size is its building.

- From the first playtest: hard calls come far too often for a new agency. A small one in a
  neighbourhood should see big missions very rarely, even with the most Chaos and little Hope.
- Chaos and Hope alone can't unlock harder calls, as winning lowers Chaos: a player who keeps winning
  would never see any.
- Later: being paired with other agencies' heroes on calls beyond the agency's size (`DESIGN.md`, Agency).

### Room to move (done)

Corridors get congested, with people queueing in doorways and unable to reach a fight. Wanted before
teams grow, and before Tuning, as it changes how every incident plays.

Milestones 22 to 24 of the plan (`DESIGN.md`, Incident), with Telling sides apart (below) and the cost
of finding paths in a crowd.

### Groups (done)

The player splits the squad into groups, as in Baldur's Gate, and chooses who leads each. Milestones 25
and 26 of the plan (`DESIGN.md`, Groups). People act near their leader rather than following them,
which the user likes.

### Things to find

Rooms hold more than people, such as loot, so that the bigger ones feel less empty.

- Some of it takes a roll to spot, such as perception or investigation, which gives utility characters
  more to do. Some rooms may be built around that.
- To decide: what loot is and what it is for (money, gear, supplies), whether investigation is a new
  skill derived from the stats as perception is, who rolls and when, and whether looking costs time in a
  rescue.

### Bigger battles

Larger teams of heroes and villains, more like a strategy game. They come with progression (Missions
sized to the agency): the early game stays at one or two heroes in small encounters, and an agency
working across a country takes a big team, or many troops sent to different rooms.

- A squad is 4, a start room has 8 places, and the hero panels fit about six at 1280x720.
- Eight heroes against nine villains run mostly smoothly. Finding paths in a fight is what costs most.
- From playtesting: groups are of little use yet with a squad of 4. The hope is that bigger squads and
  maps give them a point. An idea: choosing a team from the squad to take to a particular incident.
- To decide: the largest teams, how a squad's size is unlocked, and whether troops are controlled one
  by one or only as a group.

### Roles and tactics

Characters act by a list of priorities that the player sets, with roles as default settings
(`DESIGN.md`, Tactics). Milestones 11 to 15 of the plan, before Tuning so that numbers are not tuned
twice.

- Every role needs a weak basic ability, as abilities are random and a team may lack one.
- Left room for, not built yet: traits that bend the list, relationships that do, villains who
  remember a team, and actions opened by personality.

### More roles

DPS, tank and healer are stand-ins that make sense for now. Later there are more roles, with more
specific names of their own in place of those three, the same for heroes and villains.

- To decide: the names, and what stats, abilities and priorities set each apart.

### Exploration and stealth (done)

Scouting ahead is part of tactics (`DESIGN.md`, Exploration and stealth). Milestones 17 to 21 of
the plan.

- Scouting a mission before it starts comes with the agency's scouting, in Phase 6.
- Changes from the first playtest (done): sneaking is done by those who can, without a priority, and
  DPS and tanks keep fighting when a friend goes down. Each character has a reaction to being
  attacked. Incidents have a minimap, and heroes search for villains left once there is nothing to
  uncover.
- Changes from the second playtest (done): each hero has an Auto toggle, to take them over, and the
  player can queue orders and order a friend treated.

### Hero panel details (done)

Each hero's name shows below their portrait in an incident. Hovering the portrait shows their whole
sheet: fighting and support abilities, health, Stamina and Focus, and stats.

### Ability experience

Each of a hero's abilities gains experience as it is used, and levels up on its own.

- A level might add power, lower the cost, add range or area, or evolve it into another ability. This
  includes the basic strike.
- An ability's potential limits what levels give it. A punch levelled 100 times is very strong, but
  never outclasses a huge explosion levelled 5 times, so using a cheap ability a lot is fine.
- To decide: what counts as a use (a miss, a heal on someone barely hurt), and whether the player
  chooses what a level gives.
- It needs the UI for active abilities first, and saving (milestone 5 of the
  plan) to be worth having.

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
| - | **Campaign window** (done) | The game's own window: adds money and heroes, recovers the injured, and moves Hope and Chaos. |
| - | **Live tweaking** (maybe) | Values in `game/config/` can be changed while the game runs. |
| - | **Chosen seed** (maybe) | The game can be started with a given seed, to replay the map and layouts of a logged mission. |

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
fits, showing more where the shape differs. In incidents it keeps to the nearest half step, so that
pixel art stays sharp. Text and controls stay at the window's edges and never
shrink. The debug windows are not scaled.

### Smooth zoom

Full zooming, in and out without visible steps, with a panning camera, as other games have. Incidents
can pan, but only zoom out in half steps.

- A shader for smoothing pixel art (such as sharp bilinear) allows any zoom level without uneven
  pixels, at the cost of slightly soft edges between whole steps. The sprite sheet's 1 pixel spacing
  may bleed once it is filtered.
- Cheaper on its own, and only for high density screens: asking for the screen's full resolution
  (`highdpi`) gives sharp steps of a quarter in place of a half.
- To decide: whether to zoom towards the pointer, and whether the mission map and agency map zoom.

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

- A room covers one or more cells of a grid, all the same size (18 by 14 tiles), and can be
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

Replaced by call difficulty (`CAMPAIGN.md`), in milestone 7.

### A director for incidents

Something that keeps the player involved now that heroes explore and fight by themselves, much of it
off screen. The camera stays where the player leaves it until this is worked out.

- Ideas: time freezes or slows at critical moments, and the camera zooms in on points of tension.
- To decide: what counts as a critical moment, how often it may interrupt, and how much of it the
  player can turn off.

### Telling sides apart (done)

Heroes, villains and civilians can be told apart at a glance in an incident, by a coloured outline.
Milestone 24 of the plan.

### UI and approachability

The game is easier to get around and to pick up, while the gameplay keeps its depth: the aim is to
present the choices more clearly, not to remove any.

- To decide: which screens and controls get in the way, from playtesting, and how this relates to
  the tutorial in Phase 7.

### Visual upgrades

The game looks more exciting.

- Asset packs replace the placeholder sprites, and the shapes drawn with `love.graphics`
  (`TECHNICAL_DEBT.md`).
- Effects such as particles and camera shake.
- To decide: which asset packs, what art style, and which events get effects.
