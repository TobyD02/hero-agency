# Design

The game's intended shape. It is a living document: **Open questions** are undecided, and anything
not listed there is the current direction. Where this differs from `IDEAS.md`, this document wins.

## Pitch

You run a hero agency in a world where heroes and villains are everywhere. You start as one
neighbourhood hero working from a bedroom and listening to police calls, and grow into a business
with staff, side kicks, several hero teams and serious surveillance.

## Pillars

The player balances these:

- **Hope**: the public's faith in heroes.
- **Chaos**: the confidence of villains.
- **Relationships**: between your heroes, and with other agencies, police, governments, civilians
  and villains.
- **Economics**: money.

Touchstones: XCOM (strategic pressure), Slay the Spire (mission route), RimWorld (pausable
semi-automatic action), Football Manager (running the business through rosters and scouting).

## Structure

| Layer | What the player does | Name in code now | Name |
| --- | --- | --- | --- |
| Management | Run the agency | (not built) | **Agency** |
| Route | Plan a path through a mission | mission map | **Mission map** |
| Action | Play out one stop on the path | incident | **Incident** |

A **mission** is a map of **incidents**. An incident is played on a layout made of **rooms**
("room" means any area, not necessarily indoors).

## Mission map (short-term focus)

- A generated, branching map in the style of Slay the Spire, ending in a final boss incident.
- The player sees the whole map at the start and plans a route.
- The map marks the route taken and the stops that can be moved to next, and greys out what can no
  longer be reached.
- Combat is the most common stop and rescue less so. Supply stops are scarce: never two in a row,
  and a route passes at most one or two, depending on the map's size.
- Each stop has a type with its own character, such as:
  - **Combat**: fight villains.
  - **Rescue**: get civilians out of danger (a fire, or villains).
  - **Supply**: restock.
  - **Recovery**: idea only, not yet defined.

## Incident (short-term focus)

- Movement is tile-based: a grid for layout and pathfinding, with characters moving smoothly
  between tiles.
- The squad size varies. Each incident sets a maximum, and early in the game you are on your own.
- A squad is at most 8, and a layout has 8 hero starting places. Early in the game team-ups may
  fill some of them; later your own heroes may fill them all.
  The player controls every friendly on their team.
- Health carries over between incidents in a mission, so the route matters and supply stops are
  useful.
- Incidents have their own fail conditions. Failing one does not necessarily fail the mission, but
  counts against the mission's score. The mission fails only if the whole squad goes down.
- Real time, with the ability to pause and slow time.
- Each incident's layout is random: 3 to 6 rooms in a branching tree, with the heroes at one end
  and any boss in the room furthest from them.
- Villains patrol their own room until their team sees a hero, and go back to it once they give up
  the chase. A boss stays put until it sees one, and then goes back to where it was.
- Everyone sees about 10 tiles all round, and walls block it. The heroes share what they see. Tiles
  any of them has seen stay shown, dimmed while out of sight, and the rest are not drawn. A villain
  is shown only while a hero sees them, and a civilian from when first seen.
- Villains act from the start, seen or not, and go only after heroes their team sees. No villain can
  see where the heroes start.
- Heroes act by themselves only on what they have discovered, and go after enemies in sight however
  far the walk. Friends can always be found. Heroes explore by themselves unless that is turned off.
- A character after an enemy who goes out of their team's sight goes to where the team last saw
  them, and gives up on finding nobody there, or no way there. An attack order or taunt is then over.
  An enemy in sight comes first (with attack on), seeing the lost one again resumes the chase, and a
  move or another order ends it.
- A move order is only to a discovered tile, and the way there only over discovered tiles.
- A layout may be bigger than the window. The arrow keys, or dragging with the middle or right
  button, pan it, and a button or `c` returns to the selected heroes.
- The wheel, or `-` and `=`, zooms an incident out and back in, in steps that keep the pixel art
  sharp. Zoomed out, the names over the heroes are hidden.
- A minimap at the top left shows the whole of what has been discovered, what is in sight now
  brighter, with whoever the map would show and an outline of what the camera shows. A click or a
  drag on it moves the camera there.
- People can walk past their own side but not stop on the same tile. An enemy in the only way through
  has to be attacked to get by, whatever the priority. The downed are in nobody's way, and step aside
  if they get up where someone is standing.
- Friends make room for each other, on either side. One with nothing to do steps aside for a friend who
  needs their tile or the way past. One waiting to fight, with no free place beside the enemy, swaps
  with a friend who has one and is not fighting. Nobody attacking, blocking, treating or saving is
  moved, nor anyone with Auto off or under an order.
- One with nothing to do moves nobody. Whoever makes room, or swaps, stays put for a couple of seconds
  before patrolling or following again, and is not moved again in that time.
- Rooms have space for a fight and for people to get round each other, with doorways and passages 4
  tiles wide.
- A thin outline round each character tells the sides apart: green for heroes, yellow for civilians
  and red for villains.
- Characters act on their own from priorities and skills. The player steps in with orders such as
  "guard this civilian" or "attack this villain", and never has to. Several heroes can be ordered at
  once (Orders and Auto, below).
- A hero who goes down stays down until someone gives them first aid or they are revived at a
  resupply.
- A supply stop revives the downed, gives every hero back half of their health and refills their Focus. It has
  no incident to play.
- A hero saves a civilian by standing next to them for a few seconds, without attacking. A rescue
  has a time limit, longer for bigger layouts. It starts paused, so the time does not run until the
  player is ready. Villains ignore civilians for now.
- Layouts have obstacles that limit movement and possibly line of sight. Some may need particular
  abilities to pass.
- Performance is scored.

## Organisations

The world has other organisations besides yours: other hero agencies, villain groups, and morally
mixed ones such as a government. They are the same kind of thing, and differ in their morality, the
people in them, the stats they look for and what they put first. A mixed one might let Chaos rise
or Hope fall to make more money. Any of them can have relationships, with people or each other.

## Characters

Heroes, villains, civilians and officials are all **people**, the same kind of record. Which side
someone is on can change: a captured hero may return as a villain, keeping their history and
relationships.

- Only people who matter are saved. A passing thug or bystander exists for one incident, unless
  something makes them matter.
- Saved data is plain tables that refer to each other by stable ID. It holds what makes a person who
  they are, and everything else is worked out from that, so rebalancing does not break saves.
- A person has a name, look, stats, condition, record of what they have done, abilities and traits.
- Heroes are generated. A team is a balance of strengths and weaknesses, so a dim but violent hero
  can be worth hiring.

### Stats and traits

Six core stats in the style of D&D. There are no others for what someone can do: everything else is
derived from them. What they are like is their personality, below. The stats may be rethought later.
Traits are what someone is like, good or bad, such as refusing to kill.

| Stat | Used for |
| --- | --- |
| Strength | Power of physical attacks |
| Dexterity | Accuracy, movement and attack speed |
| Constitution | Health |
| Intelligence | How well they pick targets and who to help, and how fast they learn |
| Wisdom | Resisting panic, and noticing danger |
| Charisma | How much Hope their successes gain |

A person panics when their nerve fails, which Wisdom and level resist. They are not out of the player's control, but fail more
often or take longer at whatever they are doing. Heroes never disobey an order.

### Personality (later)

Each character has a personality profile, apart from their stats, with values such as morality, grit,
principles and psychopathy. Which values there are is not settled.

- It may open and close actions in their priority list (Tactics), past a threshold.
- To decide: which values there are and their ranges, how they change, how they relate to traits,
  and whether the player sees them.
- `CAMPAIGN.md` plans morality as a person's `alignment`, which is not built yet.

### Avoiding hits

- Every attack may be avoided altogether. The chance comes from **defence**, which is derived: the
  better of Dexterity (evasion) and the average of Strength and Constitution (toughness), so there
  is more than one way to be hard to hurt.
- A defensive ability, such as Guard, multiplies the chance.
- Villains avoid hits too, less often than a typical hero. Later the difference comes from their
  levels.

### Abilities and priorities

- A person's abilities decide what they can do. The kinds are offensive, defensive, healing,
  support, buff and sneak. Support and buffs are used for a time: taunts make enemies go for the
  user, and a buff raises one of a friend's stats. Sneaking is under Exploration and stealth. Later there are ways to weaken an enemy.
- There is a buff for each of the six stats, and nobody has one to start with for free. One use
  buffs one person, the user included. Different buffs add up, and the same one does not stack.
- A raised stat changes what comes of it: ability strength, the chance of avoiding a hit, speed and
  how fast Stamina comes back. The most health, Stamina and Focus stay as they were.
- Later, buffs do something more specific than raising a stat.
- New abilities should be easy to add.
- An ability has a power, and the stats of whoever uses it decide how much it does. A powerful
  punch does little for a weak hero, and a great deal once their Strength has grown. A recruit's
  potential is in abilities they cannot yet make the most of.
- Everyone can save civilians and has four basic abilities: a strike, a block, first aid and a
  taunt. There is no basic buff. They are the weakest there are, the least that does each job.
- A person also has 1 to 3 other abilities, picked at random. These tend to lean them towards a
  speciality, though not always, and everyone can still do the basics of every job.
- A new hero on their own is very limited, and early incidents are small to match, such as a few
  thugs.
- Every ability has a cooldown, the basic ones included. Each runs on its own, so changing the one in
  use does not wait for the last. A block's starts once it has stopped a hit, and until it is over the
  unit is still on guard but gets no help from it. Healing and first aid come in separate uses, each
  followed by the cooldown.
- Abilities cost **Stamina** or **Focus**, so a powerful one can't be used all the time. Nothing is
  free, the basic abilities included. Attacks, healing and support cost by the use, and a
  block only when it stops a hit, for less than an attack. Everyone follows the same rules.
  - **Stamina** is for the physical. It comes back during an incident, and each one starts full. It
    grows with Strength, Dexterity and Constitution.
  - **Focus** is for healing and specialist abilities. None comes back during a mission. It grows
    with Intelligence, Wisdom and Charisma.
  - Out of Focus, a hero uses their strongest ability of the same kind that takes Stamina, so basic
    first aid can always get someone up. The panel of one set to
    heal then says "No Focus to heal", as first aid restores no health. Without enough Stamina, an attack, healing or support waits and a
    block does not happen.
- Health stays as a mission leaves it, and comes back as time passes at the agency, so missions back
  to back have a cost. Focus is full again once a mission is over.
- What they do by themselves follows their **priority list**: see Tactics, below.
- Attack, block, healing, support and sneaking each have one active ability, which the player can change during an
  incident. Support's is either a taunt or a buff.
- Basic first aid only stabilises: it gets a downed person back up on 1 health. Every other healing
  ability does that too, and also restores health.

### Growth

Training (later) and missions give experience, up to level 20. Each level gives points for the player to put into the six
stats, and milestones, or chance on levelling up, can teach a new ability or change one they have.

### Relationships

- Any person can have one with any other, from -1 to 1. It is one-way, so two people need not feel
  the same about each other.
- Low enough, they will not work together, and lower still is hatred. High values work likewise.
- Later they have several parts (see Consequences), and meeting an old team mate as an enemy can
  give both sides new traits and objections.

## Orders and Auto

The player can take over any hero, mostly to keep one alive who is low on health. Nobody retreats by
themselves for that.

- Each hero has **Auto**, on by default. On, an order comes first and then they go back to acting by
  themselves. Off, they do only what they are told: no priorities, reaction, following, exploring,
  sneaking or acting in passing on a move, and an enemy's taunt does not move them. They stand and
  wait, so one sent out of a fight stays out. They can still avoid hits, but block only while
  attacking on an order.
- `t` turns it off for the selected heroes if any has it on, or else on for all of them, and a button
  on each hero's panel does it for that hero. Turning it off stops at once what they were doing by
  themselves, finishing a step under way. Turning it either way leaves their orders as they are.
- Friends treat one with Auto off as anyone else, so a healer comes to a hurt hero who is waiting.
- Everyone starts each incident on Auto, and it is not saved.
- The orders are to move, attack, save a civilian and **treat** a friend. A click on the floor, a
  villain or a civilian gives the first three, and a right click on a friend, up or down, gives the
  last: first aid if they are down, then healing until they are at full health. It works on oneself,
  and is over early once there is nothing more the healer can do, for want of the means or the Focus,
  though not for a cooldown or Stamina, which come back.
- With shift, an order goes at the end of the hero's queue. Without it, it replaces the order under
  way and the queue. Shift click on a hero changes the selection.
- One order finished starts the next with no moment of Auto between. One that can no longer be done
  (the target down or lost, the civilian saved, no way there) is dropped.
- A move queued for several heroes gives each their own tile, chosen again as it starts if taken by
  then.
- Going down clears a hero's orders. Changing a priority drops every order but the moves.
- Orders can be given while paused. Those of the selected heroes show on the map: a line through the
  places in turn, with a mark on each.

## Tactics

Combat mostly runs itself, and follows how the player has set each character up. The player is not
meant to step in all the time, but may slow or pause an incident to change someone's priorities.

### The priority list

The inspiration is RimWorld's work tab: a grid with a row for each character and a column for each
action.

- Each action is off, or has a priority from 1 (highest) to 4 (lowest). A character does the highest
  priority action that has something to do, so "heal" is passed over while nobody is hurt.
- The actions are revive, heal, support, block, attack, save civilians and explore.
- Of two actions with the same number, the one further left goes first, as in RimWorld. Block and
  attack are the exception: with the same number, the character attacks whenever ready to and guards
  while waiting to.
- Block is its own action. It has something to do while an enemy is next to the character, so ranked
  above attack it stops them attacking until they can't pay for it. A character with attack off goes
  after nobody.
- Each action that uses an ability has one, which the player chooses on the hero panel. Revive and
  heal share theirs.
- Support with a taunt has something to do while an enemy within its reach is not already taunted,
  and with a buff while there is an enemy near and a friend within reach who lacks that buff and
  would gain by it. Either is used again only as it wears off. It takes a moment and interrupts
  nothing.
- A taunted enemy has to attack whoever taunted them, until it wears off or the taunter goes down.
  A player's order comes before a taunt.
- What a new character has is set by their role (below).
- Villains lean towards easy prey: they walk further for someone badly hurt, easy to hit or healing
  others, and stay on whom they chose unless another looks much better. Heroes take the nearest.
- A friend is healed once below a share of their health set in config, and then until full.
- What a character is set to is kept from one incident and mission to the next.
- Every character has the same kind of list, whichever side they are on. Heroes and villains differ
  in their settings and in which actions are open to them, not in how they work.
- Saving civilians is an action like any other, placed wherever the player puts it.
- Any action can be turned off, so that a character never does it.
- Orders override the list. Changing a hero's priorities drops their attack, save and treat orders,
  and move orders carry on.

### When attacked

Each character has a reaction to being attacked: **fight back**, **ignore** or **flee**.

- Someone is under attack once an enemy their team can see attacks them, whether it hits, misses or
  is blocked, and until 3 seconds after the last attack.
- Orders and taunts come before any reaction, and one with Auto off has none.
- Ignoring, they carry on by their list.
- Fighting back, they go for whoever attacked them last, ahead of their list, even with attack off.
  One already attacking or blocking by their list keeps their target. A civilian they were saving by
  themselves is left.
- Fleeing, they run to the nearest friend who is up and fighting, to a place not next to an enemy, so
  one hit while beside a friend moves off. With no such place they run to where they are
  furthest from the enemies they see (as far as sight reaches is far enough), by a way that does not
  pass next to an enemy if there is one. They do in passing what they can, but do not attack.
- Fleeing ends with the attack, or at once if there is nowhere better to go, and they don't flee
  again until attacked again. They then follow their list, so a healer beside the tank goes back to
  healing, but while still under attack they go after nobody, only hitting an enemy next to them.
- Tanks and DPS start by fighting back, healers and scouts by fleeing. Villains fight back, but for
  their healers, who ignore it. No villain flees.

### The grid

A button at the bottom of an incident, or `g`, opens the grid over the middle of the screen and
pauses; closing it lets time run again, unless it was paused already. Each row shows the hero's role. A click raises a number by one,
from off to 1 and on to 4, and a shift click goes back. The last column, "If hit", is the reaction to
being attacked, and a click goes through Fight, Ignore and Flee.

Clicking a hero selects only them. Shift click adds or removes one, dragging selects several, and `a`
selects every hero, or none if all are already selected. Selection is for orders and Auto.

### How actions play

- Units can attack, heal and block on the move, but not while saving a civilian. A move order does
  not stop them: they act on whoever they pass.
- Revive and heal pick their own target: a downed friend first, or else the most damaged, themselves
  included, in sight or not. A villain sees only to their own team. A healer only leaves them for someone much worse off, and treats
  them from the side away from enemies.
- First aid takes 3 uses to get someone up, which is 3 seconds, and then heals them if the ability
  does.
- With nothing to do, a hero with attack off stays near the closest one who has it on, of their own
  group if there is one. Exploring is
  something to do, but they don't while an enemy is in sight.
- A hero saving civilians by themselves takes the nearest already seen that nobody
  else is saving. Leaving off to do something else loses the save, unless they were ordered to it.

### Later

- More UI for controlling what characters do.
- Directing any ability at any recipient, including damaging allies or civilians. This opens up
  villainous behaviour, which would tie into morality.

### Roles

A role (tank, DPS, healer or scout) is a label and a set of default settings, suggested by a character's
stats and abilities. It restricts nothing: anyone can be given any priorities. A tank, for example,
starts with taking aggro and blocking high.

| Role | By default |
| --- | --- |
| **Tank** | Draws enemies to them, then blocks. Attacks slowly. |
| **DPS** | Hits hard and often. Often frail. |
| **Healer** | Heals the badly hurt, then buffs those without a buff, and otherwise makes cheap attacks. |
| **Scout** | Explores ahead of fighting, sneaking as it goes, and fights last. |

A role is suggested by the average of its stats, and each ability beyond the basic ones counts
towards the role it suits, buffs towards healer. Anyone with a buff but a tank starts with it in
use and support on, and DPS has it level with attack. A healer needs a healing ability better than
first aid, and a scout a sneak ability. DPS comes first where two are level. A tank guards between
attacks and is the only role that starts taunting.

DPS and tanks save and attack ahead of reviving and healing, so a team does not stop fighting when
one goes down: with an enemy in sight only healers and scouts go to a downed friend, and with none
in sight anyone does. A hero saved with the former usual priorities of their role gets these, and
one the player had changed is left alone.

The hero screen suggests what to work on by role: the role's stats and those that scale the
abilities it already has for it, and offered abilities of the role's kinds. It is only a hint.

Villains have the same roles, under the same names, given by their place in their team rather than
suggested. They never get each other up, so none is defeated twice, and do not explore. Teams of one or two are all DPS,
and so is the boss.

### Which actions are open

- An action needs the means to do it, so support needs a support ability.
- Later, their personality (above), such as morality or psychopathy, opens some actions past a
  threshold and closes others below it. A far enough psychopath could be given a priority for
  attacking civilians, which would not show for most heroes.

### Position

There is no setting for holding back: the player moves a character who should. A tank keeps enemies
off the others by drawing them, and a character going to treat a friend picks the side of them away
from the attackers.

## Groups

The player can split the squad into groups, each acting by itself around its own leader.

- Everyone starts in one group. Dragging a portrait onto another puts that hero in the other's group,
  and dragging it clear of the panels gives them a group of their own. The panels are listed by group,
  with its number.
- A number key selects everyone in that group who is up. Orders go to the selection, as ever.
- The player can choose who leads a group, with a mark on the hero's panel, and can take the choice
  back. With none chosen, or while the chosen one is not exploring by themselves, it goes by role
  (Exploring, below).
- Groups and their chosen leaders are remembered between incidents and missions.
- Each group explores separately, within reach of its own leader, and leaders spread out from each
  other. One group's fight leaves another exploring.
- By themselves, heroes go only after enemies that someone in their group sees, or who are attacking
  someone in it. Once after one, they keep to it for as long as any hero sees it. The player still
  sees what every hero sees, and can order anyone to attack any of it.
- Noticing someone sneaking, and where an enemy was last seen, are shared by all the heroes.
- Healers treat their own group first, and others only within 8 tiles of walking (`config/incident.lua`).
  A treat order has no limit. The downed of a group with
  nobody left up are everyone's to help.
- Villains have no groups besides their teams.

## Hero panel

Each hero has a panel: a portrait, bars for health, Stamina and Focus, what they are doing now, a
button for Auto, and their abilities as icons.

- The button says whether Auto is on. A hero with it off and nothing to do is "Waiting", in the
  panel and under their name on the map.
- The icons are every ability: attacks, then defensive ones, healing, support and sneaking. The one in use of each
  kind is bright and the others dimmed. Clicking one puts it in use.
- An ability that is cooling down is greyed out, and its icon is uncovered in a circular sweep.
- Hovering the portrait shows the name, and health, Stamina and Focus as numbers. The panel itself
  need not show the name.
- Hovering an ability shows its name, power, what it does, what it costs, its cooldown, and the damage, healing or
  chance of avoiding a hit it is expected to give that hero.

Built: every hero in the squad has a panel, in a column down the right, selected or not, and
clicking a portrait selects them. They are listed by group, each under its number, and a mark beside
the name is filled for a chosen leader, outlined for one leading by role, and a click chooses. The icons are the first word of the ability's name, ending "..." where cut, until there
is art. The tooltip shows the name, power, cost and, for a guard, the chance of avoiding a hit; it
does not yet show expected damage or healing.

## Game log

The player can see what characters are doing: a log in the incident, like a chat window, saying who
used which ability on whom, and how much damage or healing it did. Later it may carry dialogue too.

It also shows on the characters:

- a small damage number on a hit, and the character flashes;
- "miss" on an avoided attack, or "blocked" if the target was guarding;
- a green flash on being healed.

## Consequences (later)

The score starts as a single number. It is intended to grow to cover:

- Experience for villains defeated and civilians saved. A failed mission loses the losing incident's,
  and part of the rest.
- Money, including costs for collateral damage.
- Panic (from damage) and lost Hope (from casualties).
- A hero's psychological profile: defeating villains when there is no need to (such as during a
  rescue) marks them as more violent, which is not necessarily bad.
- Morality: capturing raises it, killing lowers it, and killing civilians lowers it massively.
- Relationships with named characters only, tracked as **Affinity** (liking), **Respect**
  (professional regard) and **Trust** (confidence in your ability). Failing together damages them.
- Psychology: a hero facing a villain who beat them before may carry trauma that hurts their
  performance, and the same applies to villains.

## Villain personality (later)

A villain's profile may affect what they do. A psychopath might attack civilians once they know
heroes are near, which would reward a stealthy approach.

## Exploration and stealth

Sending someone ahead to look, ideally without being seen, is a job of its own. Everyone follows
the same rules here, whichever side they are on: how someone sees, hides and notices comes from their
stats and abilities, never their alignment.

### Villains and teams

- Villains are people, generated much as heroes are, with names, stats and abilities.
- Each villain's level is the average level of the heroes on the mission, or one either side of it.
  A harder call has more of them, not stronger ones for its difficulty.
- At level 1 a villain is about as tough as before they were generated, so weaker than a new hero.
- They arrive in teams of 1 to 5, placed together in a room. A boss is on their own.
- A team patrols its own room together, and does not warn other teams. A boss stays put.
- A villain has a role like a hero's: teams of one or two are all DPS, and so is the boss. A scout
  comes with the fourth member of a team.
- A team shares what its members can see. The heroes in an incident are one team. One villain team
  does not share with another.

### Sight

- Everyone sees all round them for about 10 tiles, villains included, and walls block it. The way
  someone faces does not matter.
- People out of line of sight cannot be seen. The walls and floor of tiles already discovered stay
  shown, and so does a civilian once seen, as they do not move.
- Characters act by their priorities only on discovered tiles, and on enemies only while they can be
  seen.
- When the enemy a character is after goes out of their team's sight, they go to where the team last
  saw them. With nobody in sight there they give up: a villain goes back to their room and a hero to
  their priorities.

### Exploring

- Explore is an action in the priority list. A character taking it walks to the nearest floor beside
  something undiscovered, going only by what has been discovered.
- With none left that they can reach, no enemy in sight and a villain still up, they search: to the
  floor out of sight that was seen longest ago, one place after another. They know that someone is
  left, not where. With no villain left they have nothing to do.
- Those exploring stay together. One leads: a scout if there is one, or else a tank, then DPS, then a
  healer. The others go their own way within about 10 tiles' walk of them, or 6 for healers: they
  uncover what they can there, apart from each other, and otherwise stay put until the leader has gone
  out of reach. The leader waits for any left far behind. One with Auto off, under an order or with explore off is not part of this, and
  one with no way to the leader explores by themselves.
- A place chosen is kept to for as long as there is something to uncover there.
- One with attack off does not explore while an enemy is in sight.
- Every hero starts with it on, at the lowest priority unless their role puts it higher, so they
  explore with nothing else to do. With it off, exploring is up to the player. Villains keep to their
  rooms, so it is not open to them.

### Stealth and perception

- **Stealth** and **perception** are skills derived from the six stats, as defence is: stealth mostly
  from Dexterity, with some Intelligence, and perception from Wisdom. Buffs to those stats count.
  Both show on the hero sheet and hero screen.
- Sneaking is an ability that raises stealth for a time and slows walking. Only some have one, and
  it takes Focus.
- It is not something the player ranks. A character with one starts sneaking by themselves when
  exploring, on their way to save, under a move order or patrolling, if they are not sneaking, in no
  enemy's line of sight, are on Auto and can pay. They do not start one to attack, treat a friend or stand still,
  and starting interrupts nothing.
- Sneaking is itself the avoiding of enemies: exploring does not steer round them.
- Someone who is not sneaking is noticed at once by anyone with a line of sight to them. Against
  someone who is, each enemy with a line of sight rolls their perception against that stealth.
- The roll is made when the line of sight starts, and again only after a while or on coming much
  closer. It is likely next to them and falls away quickly with distance.
- Until a team notices them, a character is not targeted, followed or taunted by it, and a villain is
  not shown to the player.
- Being noticed gives a sneaking character away to that whole team, and attacking to every team that
  has a line of sight to them. They are hidden again after a few seconds out of its sight.
- One who has not been noticed does not attack in passing, so a scout can be led past enemies.
- A hidden hero is faded on the map. Their panel and the word under their name say whether they are
  hidden or noticed, and the log says when someone is noticed.

### Scouting a mission

A hero can be sent to scout a call before anyone answers it, to learn more about it. The chance of
success grows with the scout's level and falls with the mission's difficulty.

### To decide

- Whether exploring should keep away from enemies: it takes the shortest way, however close.
- What scouting a mission reveals, how long it takes, and what failing it costs.

## Agency (next)

The agency is about watching over an area, which grows from a neighbourhood to a city to a country.

### Headquarters and size

How big the agency is comes from its building, as a town hall does in Clash of Clans. It decides the
area watched and how hard the calls are.

| Size | Building | Area |
| --- | --- | --- |
| 1 | Bedroom | Neighbourhood |
| 2 | Office | District |
| 3 | Station | City |
| 4 | Tower | Region |
| 5 | Skyscraper | Country |

- There are four **upgrades**, each with a level from 0 up to the building's size:
  - **Quarters**: how many heroes the team can hold. A team over it loses nobody, but can't hire.
  - **Infirmary**: the injured are back sooner, and health comes back faster between missions.
  - **Training room**: missions give more experience.
  - **Dispatch radio**: calls stay open longer, and more can be open at once.
- **Moving** to the next building needs a minimum number of upgrade levels in all, three for each size
  so far, so one of the four can be left behind. It costs much more than an upgrade.
- An upgrade or a move is a job. It is paid for at the start, takes in-game hours or days, and can't be
  called off. Any number can run at once, as far as the money goes: one for each upgrade, for its next
  level, and one move. Each takes its own time, and the clock pauses as each is done.
- A move counts only finished upgrade levels, and until it is done the most an upgrade can reach is
  still the size of the building the agency is in.
- The player chooses when to move, and is told that harder calls come with it. The agency never shrinks.
- A campaign starts in the bedroom with one hero and no upgrades. That hero is a DPS or a tank, as one
  alone who runs when attacked would be hopeless.
- In the bedroom, a difficulty 1 incident has only one or two villains, so one hero can manage it.


### Time and calls

- A real-time clock that can be paused and fast-forwarded, and pauses when something important
  happens. Tasks take in-game minutes or hours. A real second is an in-game minute, and the speeds
  are pause, normal, 5 times and 20 times, shown as a pause symbol and one, two or three play
  triangles, with more possible later.
- Anything that happens at a future time is an event on one schedule: a call arriving or
  expiring now, and later training, research, scouting or automated missions finishing. Each kind
  of event says whether it pauses the clock.
- Ordinary calls go up to a difficulty equal to the agency's size, and Chaos makes the harder of those
  likelier. One **beyond** its size turns up very rarely, however much Chaos there is. It says so, pays in
  full and costs nothing to ignore. Failing it costs as much as any other, and it does not come back.
- Calls come in every so often, sometimes several at once, with a difficulty from 1 to 5. A harder one is a longer mission,
  from a single incident up to a master plan, and stays open longer: a mugging for hours, a bank
  heist for about a day.
- Starting a mission stops the clock, and for now no time passes during it. A mission quit part way
  leaves its call open, to be played again from the start; it costs nothing unless it then expires.
- A call says what it is before it is answered, and a single incident also says whether it is combat
  or a rescue.
- A call that is ignored lowers Hope, by less than a failed mission does.
- An ignored call or failed mission can come back harder, half the time and only once. At first that
  means a higher difficulty in the same place, though never beyond the agency's size.

### The agency screen

A scene of its own, from which missions are started. It is in panels:

- **Map** (top left, the largest): a static map of the area the agency watches, one for each size, drawn
  to look its scale: a neighbourhood is a few streets and houses, a city is dense blocks and main roads,
  and a country is coast, towns and the roads between them. Each area lies inside the next, so open calls
  keep their place when the agency moves: the district has the neighbourhood in it, its main street a stretch
  of the main road, and so on up to the country. A call is a dot at a random spot on the land. Its size
  shows its difficulty, and its colour shows how long it has left, from yellow when new through
  orange to red when about to expire. Selecting it shows its details.
- **Standings** (bottom left): Hope, Chaos and money, and the other agencies in the area, good and
  bad, with their standing in the community.
- **Management** (right): the headquarters and its upgrades, hiring, and later scouting and training.

Standings and Management are mocked until the milestones that fill them in (`ROADMAP.md`, Phase 3).

### The team

- The people for hire are a database, in the manner of Football Manager: seeded when a campaign
  starts, with new people appearing now and then. Their stats and abilities are shown in full until
  there is scouting.
- A team member is paid daily. One dismissed goes back into the database. The last cannot be
  dismissed.
- Who goes is chosen for each mission, up to a squad. Those who went last time are chosen to start
  with, if they are fit. Any place left goes to a role the squad has nobody in, then to the highest
  level, with less chance for someone who is hurt.

### Money, Hope and Chaos

The agency keeps track of three numbers:

- **Money**: the agency's finances. Missions pay, and hiring and wages cost.
- **Hope**: the faith of civilians and the public in heroes as a whole, not only this agency.
- **Chaos**: the confidence of villains. The higher it is, the more often they attack and the more
  of it is dangerous, up to master plans. It rises with ignored calls and failed missions, and falls
  with successful ones.

### Losing

The first version is lost when Hope runs out. Running out of money only stops hiring. Later there are several ways to lose, such as hero
culture ending as support for heroes falls, or villains completing a master plan.

### Heroes' condition

A downed hero who is not revived is injured, and unavailable for a while. Later the outcome varies,
RimWorld-style: injury, death, or capture after a failed mission.

### The agency and its heroes

Each hero has a relationship with the agency. Making them act against their principles lowers it,
and low enough they leave.

### Later

- A base that grows from a bedroom to a skyscraper with satellites.
- Staff or resources that speed jobs up, as XCOM's scientists speed up research and its engineers
  building.
- Monitoring crime with equipment you buy or take, which is how missions start.
- Sending side kicks and scouts on easy jobs, training, or infiltration.
- Buying facilities, surveillance and hero gear.
- Training abilities and stats.
- Public relations work.
- Hiring: browsing tables of up-and-coming heroes and other staff, and building squads. Heroes
  have separate ratings for public relations and for field ability, and some are stealth or
  surveillance specialists.
- Running several teams at once in the late game.
- Other agencies are already at work in the world and take on the big missions. A small agency that
  answers a call beyond its size is paired with their heroes.
- Building relationships with police, governments and other agencies, whose help may matter in
  very hard missions.

## Technical principles

These keep the short-term work open to the later systems.

1. **State outlives scenes.** The mission (map, progress, squad) is plain data held outside the
   scene that shows it.
2. **Simulation is separate from drawing.** Incident rules run without rendering, so they can be
   tested.
3. **Outcomes are events.** The incident reports facts ("civilian rescued", "villain defeated") and
   a scorer turns them into results. Collateral damage or morality later means new events and rules,
   not a rewrite.
4. **Content is data.** Incident types, layouts and characters are tables, not hard-coded logic.
5. **Time is scaled in one place,** so pause and slow apply to everything in an incident.

## Open questions

- Where the hero panels go, and whether they fit a squad of 8.
- Whether damage, healing and blocking vary at random. They are fixed now, apart from the chance of
  avoiding a hit. If they do, a tooltip shows a range.
- Could abilities be generated, rather than only written by hand? A save holds an ability's ID, so
  a generated one would have to be saved whole.
- Whether armour and other things add to defence, or reduce damage in their own way.
- Can villains be captured as well as killed in the first version? *Proposed:* defeat only.
- How far should a hero look for villains by themselves? Now 7 tiles of walking
  (`game/incident/characters.lua`). Not settled: they could also hunt across the whole layout, or
  have a "hold position" order.
