# Architecture

## Layers

| Folder | Holds | May require |
| --- | --- | --- |
| `lib/` | Third-party code (`Slab`, a GUI for debugging, and `gamera`, a camera library not used at present) | nothing of ours |
| `core/` | Engine code that would work in another game | `core/`, `lib/` |
| `game/` | Hero Agency itself | `game/`, `core/`, `lib/`, `constants.lua` |

If `core/` needs a game value (a path, a size), the game passes it in as an argument.

## Runtime flow

`main.lua` forwards the LÖVE callbacks to a `SceneManager`, which holds one current scene.
Loading a scene calls `onExit` on the old one and `onEnter` on the new one.

In debug mode (`game/config/debug.lua`) the callbacks go to an `Overlay` in front of the
`SceneManager` instead. Outside it, neither the overlay nor Slab is loaded.

## Randomness

Each call gets a seed from the agency's stream when it arrives, which `main.lua` logs when its mission starts. The mission map is generated from it, and each
stop's layout from the seed derived from it and the stop's ID, so a layout does not depend on the
order stops are played in. Villains are generated from the same stream after the layout, so the same seed and squad level give the
same ones. Only what is generated is reproduced: patrols and avoided hits use `math.random`, and a
fight also depends on frame timing and the player's orders. When debugging a layout, note the logged
seed. Starting the game with it is not possible yet (`ROADMAP.md`, Debug tools).

## Core

- `class.lua`: creates class tables with single inheritance.
- `scene_manager.lua`: switches scenes and forwards `update`, `draw`, `wheelmoved` and `mousemoved`.
  Keys and mouse buttons go through `Input` first, and the scene gets the resulting command, unless
  `main.lua` gave the manager its own function for that command (`fullscreen`, `mute`). Mouse positions
  are in window coordinates, and scenes are told the window's size.
- `log.lua`: `Log`, the one logger, required wherever it is used. `Log.debug`, `info`, `warning` and
  `error` take a message and optional data. It keeps a capped history of every level, and prints
  those at or above its level once `main.lua` gives it an output, so it is silent in tests.
  Code logs changes rather than frames; `.claude/rules/lua.md` says which level to use.
- `random.lua`: `Random` is a seeded stream of whole numbers in plain Lua, so a seed gives the same
  numbers on any machine and in tests. `Random.derive` makes a separate seed for each ID from one
  seed.
- `audio/`: `Audio` plays named sounds, overlapping up to each one's voices, and loops one music track
  in place of any other. It is given the sounds with their files and volumes, and what to play them
  with (`love.audio`, or a fake in tests). A file that cannot be loaded is warned of and silent. Mute
  silences everything.
- `debug/`: `Overlay` draws a menu bar listing the debug windows along the top, and the game below it in a window of its own (moved down, resized and clipped, with the pointer moved up to match); a window is a title
  and a draw function given to `addWindow`. A key the game chooses hides it all. It takes events first
  and passes on those the GUI does not use: the mouse is the GUI's over it or while its menu is
  open, a drag stays with whichever it began on, and keys are the GUI's while a field has focus. The
  GUI is not scaled with the game, so it gets window coordinates. It
  is given Slab, set not to hook events itself, so it is tested with a fake.
  `Console` is the log window, with a dropdown that sets `Log`'s level. Its auto-scroll turns off when
  the player scrolls up. `Performance` is the window showing FPS and memory, read through functions
  `main.lua` gives it. `slab_scroll.lua` reaches into Slab for both, so check it when updating Slab.
- `input/`: `Input` turns keys, mouse buttons and the wheel into named commands, as its bindings say. It tells
  a click from a drag, describes the bindings for on-screen help, and carries the pointer position
  with every command. Scenes ask it how far a drag has moved, and whether a command's key is held, which it polls, so the overlay
  cannot keep held keys from the game. Scenes are given it in `onEnter`. Changing scene forgets the held buttons.
- `nodes/`: `Node` (has a position) is the base of `Scene`, `Sprite` and `Camera`. A `Camera` shows
  the world around its position, zoomed so that a given area fits the window, and converts between
  window and world positions, says what part of the world it shows, and can be panned within limits. Given a scale step, its scale is the
  nearest multiple of it to what fits, and it can be zoomed out a step at a time. The incident's
  step is 0.5, which puts a whole number of screen pixels on each pixel of its sprites (apart from
  the boss, drawn at three times its size). The mission map has no step.
- `ui/`: `Button` is a labelled box, given its colours. `UiLayer` is what scenes draw
  text and controls in: placed by the window's edges, larger in a big window, never smaller than
  designed.
- `graphics/`: `SpriteSheet` cuts an image into `TextureRegion`s. `Outline` draws a line one texel
  wide round the shape of a region in a given colour, with a shader that looks no further than the
  region, so neighbouring ones are not picked up. A `Sprite` given one draws it with itself, fading
  with the sprite's tint but keeping its own colour. If the shader does not compile, `compile` logs a
  warning and gives nil, and nothing is outlined.
- `save.lua`: `Save` writes a plain table (tables, strings, numbers and booleans) as a Lua file and
  reads it back, through file functions it is given (`main.lua` gives it `love.filesystem`'s). Keys
  are sorted so the same table gives the same text. Reading runs the text with no access to
  anything, refuses compiled code, and gives nil, with a warning, for a damaged file.
- `math/`: `Vec2`, `Rect`, `Polygon` (whether a point is inside, and a bounding box),
  `LineOfSight` (whether the straight line between two tiles of a grid is clear, the same both ways),
  and
  `Pathfinding` (A* on a square grid, eight directions, no cutting past a blocked tile, to a tile or
  to the nearest of those that will do).
- `time/`: `SimClock` counts game minutes at a speed of 0 (paused) or a multiple of a base rate,
  and starts paused. `Schedule` is a queue of events, each with a time, a kind (a name) and plain
  data, earliest first and in the order added for the same time. It works on a data table it is
  given, so it is saved as it is. Neither knows what the events are.

A new LÖVE callback (such as `keyreleased`) needs three additions: `main.lua`, `SceneManager` and `Scene`, or `Input`
in place of `Scene` if it gives commands. `Overlay` needs it too.

## Game

- `config/`: the values you would tune, as plain Lua tables: `characters.lua`, `people.lua` (how
  heroes are generated and what their stats come to), `villains.lua` (villains' stats by role,
  teams and the boss), `growth.lua` (levels, stat points and ability
  offers), `incident.lua`
  (healing, slow motion, rescue, rooms in a layout, patrols), `mission.lua` (squad and map size),
  `score.lua` (points and rescue ratings), `sounds.lua` (sound and music files and volumes) `team.lua` (people for hire, hiring cost and wages), `headquarters.lua` (what each upgrade costs, takes and gives by level, and what each move takes) and `debug.lua` (log level, debug mode and the overlay's key). `bindings.lua` says which
  keys and mouse buttons give which commands. `look.lua` holds the looks that more than one file
  shares. Other looks and layout are constants at the top of their file.
- `content/`: definitions and word lists. `names.lua` holds the names people are given, and
  `abilities.lua` the abilities, each offensive, defensive, healing, support, buff or sneak, with a power, a cost in Stamina or Focus and
  often the stat that scales the power.
  `tactics.lua` holds the actions, in the grid's column order, and `roles.lua` the tank, DPS,
  healer and scout roles with the priorities each starts with.

- `people/`: `Generator` makes a `Person` (id, name, look, the six stats in `stats.lua` and
  abilities: the basic ones and 1 to 3 others, and any basic one a saved person lacks is given to
  them as the campaign is restored), with no name or look shared while there are enough.
  `Profile.derive` works out what an incident needs to play one: health, Stamina and its recovery,
  Focus, speed, the chance of avoiding a hit (`Defence`), and each ability with its stat counted. `Roles`
  suggests a role from stats and the abilities beyond the basic ones, which gives a hero their
  starting priorities (with support on and a buff in use for anyone with one, tanks aside), and a
  healer their cheapest attack. `Advice` says which stats and offered
  abilities suit it, which the hero screen marks. It is worked out each time, not saved,
  and a hero's saved `setup` goes over it.
  `Senses` gets stealth and perception from the stats.
  `Resources.derive` gets Stamina from the physical stats and Focus from the mental ones.
  `Villains` makes a `Person` for each role asked for, at about the squad's level, raising them and
  spending their points and offers itself, and `VillainProfile` derives their profile: the same as a
  hero's, but slower, with less far to walk for a target, easy prey, no revive or save, and more for the boss.
  They are made for each incident and not saved. `Growth` gives experience and levels (`config/growth.lua`): each level gives stat
  points, and some add an offer of abilities the person lacks to `offers`, which is taken or
  declined later, giving one up if they hold the most allowed. `AbilityText` words an ability's
  effect and cost. `Condition` is what a person has left of their health after a mission,
  which comes back as the agency's time passes. All are
  plain Lua and tested. Charisma only scales abilities, and there is no accuracy. The campaign makes the heroes once, and they
  are the same in every mission and after quitting. A hero down at the end of a mission has
  `injuredUntil` set, and stays off missions until the agency's clock passes it. `setup` holds the
  priorities and abilities in use as the last incident left them, which the next one starts with.
- `campaign/`: `Campaign` is the saved state (`CAMPAIGN.md`, Saved data): the player's
  organisation, the people (those for hire included), the world's Hope and Chaos and the campaign's random stream, with IDs
  taken from one counter. `Standings` changes Hope, Chaos and money by the call's difficulty
  (`config/stakes.lua`), and `Campaign.finishMission` applies how a mission went: the standings,
  whether a failed call comes back, the mission's experience shared among those who went
  (won or not, the downed included), and who is injured. It
  is made from a seed or restored from a save (`restore` refuses one it cannot play), and
  `toData` gives what to write. `Roster` says who is on the team and who is for hire, which is
  anyone in no organisation: it hires, dismisses (never the last of the team, and they are then for
  hire again), adds newcomers up to a limit and pays wages, taking no more money than there is
  (`config/team.lua`), and hires no more than the Quarters hold, though the debug window's free hero
  joins anyway. `Headquarters` holds the rules of the building, its upgrades and the jobs under way (one
  for each upgrade at a most, and one move),
  all on the player's organisation: it takes the money as a job starts, has the agency schedule its
  end with an event that says which job it is, and finishes it by its kind (`upgrade` or `move`). The campaign reads the upgrades' effects
  where they apply, and notes everyone's health before finishing a job, so a faster infirmary makes
  nobody's jump. A save from before there was a building is filled in as it loads, with the smallest
  one whose quarters can hold its team, and the one `job` of an older save goes into the
  list, with its event named for it. `SaveCheck` says why a save can't be played. What each upgrade is called and does in words is in
  `content/upgrades.lua`, and the buildings' names by size in `content/buildings.lua`. A new campaign has its team and a database of people for hire. The team is
  listed in the order its people were first known, not the order they were hired. `main.lua` loads it at the start, or makes a new one, and writes it as each mission
  starts, as it ends and on quitting.
  During a mission only the heroes' `setup` changes, as each incident ends.
  The save is `campaign.lua` in LÖVE's save folder (`config/campaign.lua`). It also holds the
  agency's clock and calls (see `agency/`), so quitting mid-clock carries on from the same time. An
  older save version is not played: a new campaign starts. With no Hope left the campaign is over,
  and `GameOverScene` offers a new one.
- `debug/`: `CampaignWindow` is the game's own debug window, Campaign: it shows money, Hope, Chaos and
  the injured, and has buttons that add money, recover everyone, move Hope and Chaos, add a free
  hero, finish the headquarters' jobs and move up a building, each saved at once. It changes the campaign only, so a mission in play is left as it is, and
  the team screens show the change when next opened. `main.lua` loads it with the overlay, in debug mode only.
- `agency/`: the agency's time and calls (`DESIGN.md`, Agency). `Agency` holds a `SimClock`, a
  `Schedule` and the open calls, all in a data table that is part of the campaign's save. `update`
  lets time pass: an event falls due at its own moment, is handled by its kind in
  `event_kinds.lua` (`call_arrives`, which pauses the clock, and `call_expires`; another kind is
  another entry; `newcomer_arrives` and `wages_due` ask the campaign to add someone for hire and to
  pay the team; `job_done` pauses and finishes one of the headquarters' jobs), and a notice from a kind that pauses stops the clock there. `CallGenerator`
  makes a call (difficulty by the weights for the agency's size, a kind of that difficulty from `content/calls.lua`, a seed for
  its mission, a random spot on the map that is inside the land polygons, a lifetime from its difficulty) and the wait to the next. The agency keeps its own random stream, saved with it, so a
  reload carries on with the same calls. A game loaded mid-clock starts paused. A call stays open
  until its mission ends, so one quit part way is played again from the start, with the same seed.
  No time passes during a mission. A call that expires is ignored, which
  costs Hope and raises Chaos. An ignored call or failed mission comes back half the time
  (`call_returns`): later, at the same spot, one difficulty harder but no harder than the size, and only
  once. A call harder than the size when it arrives is marked `beyond`: ignoring it moves no standings,
  and it never comes back. Calls arrive one to three at a time. The more Chaos,
  the likelier a hard call and the shorter the wait for the next. The agency is given the next ID,
  the Chaos, the size, the map of the size and what to do about an ignored call by the campaign. When the
  size is no longer that of the map the calls are on (`mapSize` in its data), after a move or on loading an
  older save, the campaign has `Agency:fitToMap` move the open and returning calls, by `AreaMove`.
  Calls in an older save that have no kind or seed are dropped. `GameTime` words
  times, and `CallColour` gives a call's colour from the share of its time left. The rest draw:
  `MapPanel` (the map and its dots, and which dot is under a point), `ClockBar` (time, speed
  buttons, the last notice), `CallDetails` (with the Answer button's place), `StandingsPanel` (Hope, Chaos, money, and what each hero has left or how long they are injured), `ManagementPanel` (the team's size and wages, the buttons to the team and headquarters screens, the
  jobs under way, soonest first, and what is not built yet), and `PanelFrame`. The numbers are in `config/agency.lua`.
  The maps are data, listed by size in `content/maps.lua`: land, where calls can be, layers of shapes
  and lines named by kind, and where the map of the size before lies (`previous`). The files in
  `content/maps/` make what is repeated, such as houses, with `MapShapes`, from fixed seeds, when they
  are loaded. `MapArt` holds what each kind looks like and draws a map; `MapPanel` has it drawn into a
  canvas, again only when the map, the panel or the window's scale changes, and draws the dots over it.
- `mission_flow.lua`: `MissionFlow` switches between the map, incident and summary scenes. It holds
  the map, squad and scorer, so progress, health and score survive the switch. A mission of a single
  incident goes straight to it, with no map. A supply stop gives the squad back part of its health and all of its Focus, and has no incident.
  The summary, which shows what each hero gained, follows the last stop, or any incident that leaves the squad down, and the mission has
  failed if the squad is down or its single incident was lost. It tells `main.lua` as the mission
  ends, which saves the campaign.
- Sounds: `main.lua` makes one `Audio`, starts the music and passes it through `MissionFlow` to the
  scenes, which play a click for their buttons. In an incident, `IncidentSounds` compares health,
  saved civilians and the outcome with what it last saw, and plays what has changed, so the rules
  know nothing of sound. The files are in `assets/audio/`.
- `scorer.lua`: `Scorer` turns the events an incident reports into the mission's points and counts,
  and rates rescues. It also counts experience, which leaves out the rating and is cut for a failed
  mission. It is tested.
- `scripts/simulate_incidents.lua` (outside the game) plays many incidents with everyone on Auto and
  prints the share won, to set sizes and pace by.
- `squad.lua`: `Squad` is each hero's profile and their health and Focus between incidents, starting with the health
  they have left from before and full Focus. Once every hero is down the mission
  has failed.
- `scenes/`: one file per scene. `AgencyScene` is where the game starts, with the map, standings
  and management panels, and the mission scenes return to it. Answering the selected call starts its
  mission, unless every hero is injured: `PickTeamScene` chooses who goes, and backing out leaves
  the call open. `HeadquartersScene` shows the building and the upgrades, to start a move or an upgrade from. `TeamScene` lists the team,
  to dismiss from (two presses), and who is for hire, with the places taken and why hiring is off. From
  it, `HeroScene` shows one hero's level, stats and abilities, and is where points are spent and offers
  answered. A mission
  scene owns its camera and world objects. It draws the world
  through the camera and its text and controls through a `UiLayer`, including words that belong to
  something in the world, and converts mouse positions to whichever it is testing. It reports what
  happened through a callback given to `new` and does not load other scenes itself.
- `team/`: parts of the team screens. `PersonTable` lists people with their level, stats,
  abilities and one or two buttons each, a page at a time, turned by the wheel or its buttons. `PersonState`
  words whether someone is injured, or what they have left. `SquadSuggestion` picks who is chosen to
  start with, from who went last (`Campaign:getLastSquad`). `SquadChoice` is who is being sent, from
  those fit to go and up to the squad size, and is tested. `AbilityOffer` is the hero screen's choice
  of a new ability.
- `mission_map/`: `MissionPlan` turns a call into its map and incident size, by its difficulty and
  the agency's size (`config/mission.lua`). `MissionMap` generates the stops, arranged in floors from a start to one
  last stop (a boss at difficulty 4 and 5), and holds the current one, the route taken and each stop's
  incident outcome. It says whether a stop or link was taken, is next, is further ahead or can no
  longer be reached, which the view colours. One floor is all rescues. Maps long enough have supply stops, on floors that aren't next to each other, and the rest are combat or rescue by
  their weights in `game/config/mission.lua`. It draws nothing, so it is tested. `MissionMapView` draws it in the world
  and finds the stop under the mouse, which it labels with its type. `SquadPanel` lists each
  hero's name, health and stats.
- `incident/`: what is played at a stop. `Incident` holds the rules and draws nothing, so it is
  tested. `Cast` sets up the units, generating the villains, and `Parts` wires up the parts below. `Incident` passes orders
  and questions on to them, and each has one job: `Selection` (the heroes orders go to), `Orders`,
  `FreeTiles` (where a hero can be sent), `Obeying` (sets about each unit's orders in turn and drops
  those done or impossible),
  `Turns` (gives each unit its moment with the enemies its team can see, moves them, has every team look again, and drops any event
  that would give away someone out of sight), `GroupSight` (narrows those enemies, for a hero, to the
  ones their group goes by),
  `Groups` (which group each hero is in, whom the player has chosen to lead it, and who leads now),
  `Behaviour` (what a unit does each moment), the actions it chooses between: `Engaging` (attack and
  block), `Healing` (revive and heal, moving round with `SafeSide` to the side of a friend away from
  enemies), `Supporting` (support, which hands on to `Taunting` or `Buffing` by the kind of ability in
  use, with `Effects` holding the `Taunts`, `Boosts`, `Sneaks` and `Threats` and wearing them off; `Threats`
  is who is under attack, by whom and since when, noted by `Turns`, and what they are doing about it),
  `Reacting` (what is done about being attacked: which reaction applies, and where one fleeing runs),
  `Sneaking` (not an action: `Behaviour` has it start a unit going about sneaking), `Rescuing` (saving
  civilians) and `Exploring` (walking to where something is left to discover, or failing that
  searching for the villains left, with `ExploringParty` choosing who leads and what is within the others' reach of them), `Treating` (the treat order,
  done by `Healing`), `Targeting` (whom to go after:
  the nearest, or for a villain the easiest prey),
  `Attack` (one hit), `Pursuit` (walking to where an
  enemy out of sight was last seen, and saying when to give up), `Sightings` (one for each team: what
  its members see between them, and where they last saw each enemy), `Noticing` (part of each
  `Sightings`: which enemies in line of sight the team has made out, rolling against those
  sneaking), `Patrol` (with each team's `PatrolTeam`), `Navigator` (walking distance,
  steps and reach, past friends where there is no way round, naming the enemy in the way), `Walk`
  (moving along a path), `MakingRoom` (once all have acted, has a friend step aside or swap for one that
  `Navigator` found nowhere to stop on the way), `Occupancy` (who is on or bound for a tile), `Vision` (what can be seen
  from a tile, and the walls that shows, worked out once for each), `Visibility` (what a team sees between them and has
  discovered), `Picker` (what is under a point), `Objective` (time limit, outcome and events) and `Clock`
  (pause and slow, and a hold that stops time while the grid is open). Each unit has a `Loadout`:
  its abilities, and the one in use for attacking, blocking, healing, support and sneaking. Its `Tactics`
  holds a priority from 1 to 4, or off, for each action, and its reaction to being attacked, both
  starting with its `Character`'s, and orders the actions it has the means for. Its `Attributes` are its `Character` with any buffs counted: the chance of
  avoiding a hit, speed, Stamina recovery and ability strength, but not the most health, Stamina or
  Focus. Attributes also hold
  whether it is sneaking, and give its stealth and perception. Its `Cover` holds which enemy teams
  have a line of sight to it and which have noticed it. A unit also has a `Chase` (whom it is after, its team's `Sightings` and the way it is
  taking there), `Instructions` (whether it is on Auto, the order under way and those queued, each
  with a kind whose start and end are in `Obeying`), `Vitals` (health, and first aid once down), an
  `Energy` (a `ResourcePool` each for Stamina and Focus: Stamina comes back during an incident and
  Focus does not; and `Cooldowns`, for the abilities just used), and a `SaveTask` for the civilian it has taken on, ordered or chosen. `UnitSetup`
  reads and applies how the player has set a unit up. Other code and tests go through `Incident`,
  not the parts.

  An incident has heroes and villains (`Unit`), the selection (none, one hero or several, by click,
  drag, shift click, or all at once), orders and their queue, Auto, each hero's priorities and active
  abilities, fighting, healing, the outcome, and pause and slow. Once the outcome is decided nothing
  more happens: nobody moves, attacks or heals, so no more of their sounds play. Each action says
  whether there is something to do and does it, and `Behaviour` takes the first in the unit's list
  that has, noting it on the unit as what it is doing: a unit blocks a hit only while that is block.
  With block and attack on the same number, the list puts attack first when the unit is ready to and
  block first while it waits. A move order comes before the list: a unit under one keeps walking,
  and only does what its list can in passing, to what is next to it. A unit not on Auto has no list,
  passing, reaction, patrol or sneaking: only the action its order names. `Behaviour` has `Obeying`
  move on to the next order before it chooses. Any walking unit does the same,
  so chasing or following does not stop it. A unit under attack, with no order or
  taunt, reacts before going by its list: fighting back puts the attacker in place of the list unless
  it would attack or block anyway, and fleeing moves it a tile at a time, acting in passing but not
  attacking. Attack, save and treat orders are put at the top of the list; a
  saving unit attacks, treats and blocks nothing. Attack goes after the ordered target, or else
  whoever has taunted the unit, or else its own pick of the enemies within sight (the nearest, or
  with `prey` in `config/villains.lua` the one most worth the walk, measured as walking distance;
  a hero's has no limit, so it is any enemy in sight). The enemies a unit is given are only those it
  can see (a hero's narrowed by group, as above), and an attack order or taunt is given up once its object is not among them. Block is only for an enemy next to
  the unit, and while it can pay. Revive and heal go to a friend who is down, or one hurt enough
  (`config/incident.lua`), and then heal them to full. Support taunts every enemy within the
  ability's reach that is not taunted already, or, with a buff in use, buffs the nearest friend in
  reach, itself first, who lacks it and would gain, while an enemy is near. With nothing to do, a unit with attack off stays near
  a friend, and others patrol if they have a home. Each attack may be avoided, by the same random
  function as patrols use. An ability is paid for in Stamina or Focus: each attack, each hit
  blocked, each use of support or a buff, and each use of healing or first aid. Each of those starts the
  ability's cooldown, a block's when it stops a hit. With too little
  Focus, the strongest ability of its kind that takes Stamina is used instead. With too little of
  that, an attack, healing or support waits, and a defensive ability gives no bonus. A downed hero
  takes no part until given first aid for long enough, though one that goes down mid-step finishes the
  step, so as to lie on a tile. Villains in one room
  are a team, and the boss, on its own, only goes back to its post. A team patrols its room a leg at a time: with no enemy in
  sight each strolls a tile at a time towards its own floor tile near a random spot, and once all
  have arrived or been shut out they rest and pick another. `Incident.new` can be given the random
  function this uses, and the one the villains are generated with.
  `Groups` reads each hero's group and whether they are its chosen leader from their setup as the
  incident starts, and writes them back with it. Each group is a party of its own in `ExploringParty`,
  with the chosen leader where they can lead, and places near another group's leader count as more
  walking to a leader, as places near a friend's do to the rest. `GroupSight` gives a hero the enemies the squad sees that someone up in
  their group has a line of sight to (`Vision:canSee`), that are attacking one of them, or that the
  hero is after, ordered to or taunted by; orders, chases, taunts and actions all go by that. `Healing`
  puts first those `Groups:isOwnConcern` (their group, or a group with nobody up), and goes to others
  only within `healOtherGroupWithin`. Noticing and last seen places stay the squad's. The number keys
  select a group.
  `Controls` holds `PriorityGrid`, a row for each hero, with their role, a column for each action and one for their reaction, opened by a
  button along the bottom, and the hero panels down the right, which `HeroColumn` places by group
  (tested) and `HeroPanel` draws, each with its portrait (click to select, drag to change group, hover
  for their whole sheet, worded by `HeroSheet`), name and role, a mark for the group's leader, health, Stamina and Focus bars, what they are doing (worded by `HeroStatus`), a button for Auto, and their abilities, which a click
  puts in use and `CooldownSweep` shades while they cool down. `PortraitDrag` says which group a
  dragged portrait would move to when let go, `PortraitDragView` shows it, and `PanelTooltip` draws the
  panels' tooltips. The scene's camera is moved by `IncidentCamera`, and its help is in `incident_help.lua`. `Layout` reads a grid of walls, starting tiles and the space outside from text rows,
  and knows which room each tile is in. `Generator` makes those rows at random for each incident: a
  start room, then more rooms from `room_set.lua` (written by hand in `rooms/`, in the format of
  `room.lua`), each added at a free doorway of one already placed, on a grid of cells. The number of
  rooms and the most villains come from the call's difficulty. A layout has as many villains as its
  rooms have places, up to that most (itself picked from a range where the size gives a fewest), which `Teams` gathers into teams of 1 to 5, each standing
  together in one room, where none can be seen from a hero's starting tile, and never in the start or boss room. Only one room is added to the start room. It keeps the boss place in one of the rooms
  furthest from the start, only in the boss incident, and that room has no villains. `Arrangement`
  joins the placed rooms, opening the doorways that make up the tree and walling up the rest.
  Each team has a `Visibility`, worked out again as one of them changes tile: the tiles in sight, and
  those ever discovered, walls beside seen floor included. A team sees what any of its members does,
  within `sightRange` (`config/incident.lua`), and no other team learns of it. The heroes are one
  team, and the boss is one by itself.
  A sneaking enemy that a team has not noticed is hidden in its `Visibility`, so `sees` and `isShown`
  are false for them, and so is everything that goes by those: what units act on, what the player is
  shown and may click, and last seen places. `Turns` has every other team with a line of sight notice
  an attacker, and reports a `noticed` event for one given away. A villain's friends, whom they heal, buff and follow, are their
  own team. A unit goes after any enemy its team sees, and to treat a friend within `treatWithin` of
  walking. An attack order, taunt or chase whose object goes out of sight leads to where the team last
  saw them; arriving there, or finding no way, has the whole team forget, which ends it. The way is
  searched for once, as the place does not move. Only discovered tiles are drawn, dimmed out of sight, and a villain
  only while seen. Heroes plan paths over discovered tiles alone, and a move order elsewhere is
  refused. An order to where an unseen villain stands is taken, and stops short once they are seen.
  Explore goes to the nearest discovered floor with an undiscovered tile on one of its four sides
  (`Visibility:bordersUnknown`), found by one search outwards (`Pathfinding.findNearest`). The leader
  (`exploreOrder`) looks anywhere, and the others only within `exploreReach` of them, with places near
  a friend's counted as more walking; one out of reach walks back to them. The place
  and route are kept while it still borders something unknown and the unit is where the route left it;
  finding nothing is kept until something new is seen. With nothing found, a villain up and no enemy in
  sight, the same search goes to floor out of sight with the lowest `Visibility:getLastSeen`, the
  nearest of those. That place is kept until it is in sight.
  A rescue also has `Civilian`s and a time
  limit, the rooms' times added together: a save order sends a hero to stand next to one until the
  save is done, and it ends when everyone is saved or time runs out, won if enough were. The boss
  incident adds a boss to the layout's villains. `getEvents` reports what has happened (villains
  defeated, civilians saved, a rescue finished) without scoring it. `takeCombatEvents` hands over
  each hit, miss, block, heal and taunt since it was last asked, and each downed hero got up, naming
  the ability. The scene gives them to `GameLog`, which words them as lines that `GameLogPanel`
  draws, and to `HitEffects`, which holds the flashes and floating words. Both go by the incident's
  time, so they hold while paused. Positions are in tiles. `IncidentView` draws it all in the world,
  with sprites from `CharacterSprites`, which outlines them in the side colours of
  `game/config/look.lua` (the minimap's marks use the same), and `WorldWords` puts the names under heroes and villains, and the floating words, over it in the
  UI. `OrderMarks` draws each hero's path and the orders of the selected, and `WorldClicks` says what a
  click on the world orders. `Heading` draws the title, status and time left. `Minimap` fits what the heroes have discovered
  into a box in UI coordinates, turns points of it into tiles and back, and lists whom to mark; it is
  tested, and `MinimapView` draws it. It works the tiles out again only when
  `Visibility:getRevision` changes. `IncidentCamera` moves the camera for a click or drag on it.
  `Incident:update` is the only place time is scaled, by `Clock`'s
  scale. A rescue's scene starts it paused. The scene shows Continue once the incident is won or
  lost, and stores the heroes' health in the squad on the way out. The arrow keys and dragging with
  the middle or right button pan the scene's camera, whose position stays inside the layout. A
  layout too big to fit starts centred on the selection, and a button returns there. A hero with no
  health starts down.

## Tests

`spec/` holds busted tests, run by plain LuaJIT without LÖVE. They can require any module that does
not call `love.*` when loaded or in the code under test.
