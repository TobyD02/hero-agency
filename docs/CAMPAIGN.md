# Campaign technical design

How the agency in `DESIGN.md` is to be built. Only what `ARCHITECTURE.md` describes exists: as each part is built, what it
says moves to `ARCHITECTURE.md`.

## Saved data

One plain table with no functions or object references, so it can be written out as it is.
Everything refers to everything else by ID.

```lua
{
  version = 1,
  nextId = 14,
  randomState = 8812734,
  agency = agency,        -- the clock, the schedule and the open calls
  hope = 70, chaos = 20,  -- the world's
  playerId = 1,           -- the player's organisation
  organisations = { [1] = organisation },
  people = { [3] = person },
  relationships = { [3] = { [7] = 0.4, [1] = -0.1 } },  -- from, then to
}
```

```lua
person = {
  id = 3, name = "...", look = 6,
  organisationId = 1,     -- nil for someone who belongs to none
  alignment = 0.6,        -- morality, from -1 to 1
  level = 2, experience = 40, unspentPoints = 0,  -- experience is towards the next level
  offers = { { "jab", "parry" } },  -- abilities to choose from, not yet answered
  stats = { strength = 8, dexterity = 12, constitution = 10,
            intelligence = 9, wisdom = 11, charisma = 10 },
  abilities = { "basic_strike", "haymaker" },
  setup = { priorities = { attack = 3 }, attack = "haymaker", group = 2, leads = true },  -- as last used;
                          -- `leads` is being their group's chosen leader, and no `group` means 1
  traits = { "refuses_to_kill" },
  condition = { health = 0.6, at = 2310 },  -- health left after the last mission, as a share
  injuredUntil = nil,     -- in-game minutes
  record = { missions = 1, villainsDefeated = 3, civiliansSaved = 0, timesDowned = 0 },
}

organisation = {
  id = 1, name = "...",
  alignment = 0.6,
  money = 500,
  building = 1,           -- the player's only, as are the two below
  upgrades = { quarters = 1, infirmary = 0, training = 0, radio = 0 },  -- levels, by ID
  jobs = { { kind = "upgrade", upgrade = "radio", level = 1, doneAt = 2790 } },  -- under way, in the
                          -- order started; older saves have one `job`, moved into the list
  priorities = { money = 0.3, hope = 0.6, chaos = 0.1 },  -- how much it cares about each
  statWeights = { strength = 1, charisma = 2 },           -- what it looks for in people
}

agency = {
  time = 2310,                 -- in-game minutes since the start
  randomState = 5519,          -- its own random stream, for calls
  calls = { [12] = call },     -- the open ones
  schedule = { nextSeq = 3, entries = { event } },
  mapSize = 1,                 -- the size whose map the calls are on; older saves have none
}

call = { id = 12, difficulty = 2, kind = "break_in", seed = 5519,
         x = 311.2, y = 140.5,                          -- a spot on the area's map
         arrivedAt = 2200, expiresAt = 2440 }           -- later: escalation

event = { at = 2440, kind = "call_expires", data = { callId = 12 }, seq = 2 }
                          -- a `job_done` says which job: data = { kind = "upgrade", upgrade = "radio" }
```

- Hero agencies, villain groups and bodies such as a government are all organisations. They differ
  in alignment, priorities and people, not in kind. The player's is one of them.
- People and organisations take IDs from the same `nextId`, so a relationship can join any two.
- Health, damage and speed are not saved. They are derived from stats.
- Abilities and traits are definitions in `game/content/`, saved only by ID. An ID is never reused
  or renamed.
- `version` lets a later game convert an older save.

## Between agency and mission

A mission is given a **brief** and hands back a **report**. It never changes the campaign itself.

```lua
brief = { seed = 5519, kind = "robbery", difficulty = 2, heroes = { profile } }

report = {
  outcome = "won",
  events = { { type = "villain_defeated", by = 3 }, { type = "hero_downed", id = 3 } },
}
```

- A **profile** is what an incident needs to play someone: ID, look, maximum health, speed,
  chance of avoiding hits and abilities with their numbers already worked out. One function derives it from a
  person.
- One place applies a report to the campaign: pay, Hope, Chaos, experience, injuries and
  relationships. This extends how `Scorer` reads events now.

## Calls and difficulty

A call has a difficulty from 1 to 5, which sets how many stops are played on a route through it.

| Difficulty | Stops | |
| --- | --- | --- |
| 1 | 1 | One combat or rescue incident, with no map |
| 2 | 2 to 3 | |
| 3 | 3 to 5 | |
| 4 | 5 to 7 | |
| 5 | 7 to 9 | Master plans |

Only difficulty 4 and 5 end in a boss, and only calls of 4 or more stops have supply
stops.

## Abilities

```lua
haymaker = { kind = "offensive", stat = "strength", power = 36, cost = 64, cooldown = 1.6 }
```

`power × stat ÷ 10` gives its strength. A defensive ability instead multiplies the chance of
avoiding a hit by its power. An ability that behaves in a new way adds a new effect
module; one that only differs in numbers is just data.

## Random seeds

- Missions are already seeded (`ARCHITECTURE.md`, Randomness).
- The campaign has one stream, whose state is saved.
- Each call gets its own seed when it arrives, and that is its mission's seed.

## Saving

- A Lua file, loaded as data with no access to the game.
- `core/save.lua` reads and writes tables, and is given the file functions.
- One save only, written automatically after each mission and on quitting, so results stick. No saving during a mission.

## Modules

| Path | Job |
| --- | --- |
| `core/random.lua`, `core/save.lua` | Seeded random numbers; saving tables |
| `game/content/` | Ability, trait and call definitions |
| `game/mission_map/` | Turning a call into its mission |
| `game/people/` | Generating people, deriving profiles, levelling |
| `game/campaign/` | The saved state, the clock, calls, and applying reports |

## Starting values

First guesses, so that building needn't wait on them. All go in `game/config/`.

**People**

- A new hero has 8 in each stat and 12 more points spread at random. 10 plays like today.
- Maximum health is Constitution × 10. Speed in tiles a second is 4 + Dexterity ÷ 10.
- Defence is the better of Dexterity and the average of Strength and Constitution. The chance of
  avoiding a hit is defence × 1.5%, to a most of 50%.
- A level gives 2 points. Level 2 takes 250 experience, and each level after it 1.3 times the one
  before.
- A mission gives 50 experience for a villain defeated and 100 for a civilian saved, shared among
  the heroes on it. A failed one loses what the losing incident gave, and half of the rest.
- Levels 5, 10, 15 and 20 offer a choice of 2 new abilities, which can be declined. A hero with 3
  besides the basic ones gives one up to take another.

**Villains** (`game/config/villains.lua`)

- A villain's level is the squad's average, rounded, or one either side of it, from 1 to 20.
- At level 1 it has its role's stats and 2 more points spread at random. Speed is 3 + Dexterity ÷ 10,
  and Stamina 1.75 times what their stats give.

| Role | STR | DEX | CON | INT | WIS | CHA | Usual health | Beyond the basic abilities |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| DPS | 7 | 5 | 5 | 4 | 4 | 4 | 50 | None |
| Tank | 6 | 3 | 8 | 4 | 4 | 4 | 80 | None |
| Healer | 5 | 5 | 4 | 4 | 8 | 7 | 40 | Bandage, Embolden |
| Scout | 6 | 8 | 4 | 4 | 5 | 4 | 40 | Shadow walk |

- Each level's points go at random to the stats of its role, and of an offered ability it takes one
  of its role's kinds, or else any it has the Stamina or Focus to use, until it can hold no more.
- The boss is a DPS with 6 times the health, 6 more damage a strike, 3 more
  points of avoidance and a base speed of 2.5.

**Abilities**

| Ability | Kind | Stat | Power | Cooldown |
| --- | --- | --- | --- | --- |
| Basic strike | Offensive, everyone has it | Strength | 6 | 0.8 s |
| Jab | Offensive | Dexterity | 9 | 0.8 s |
| Punch | Offensive | Strength | 15 | 1 s |
| Shock palm | Offensive | Intelligence | 22 | 1.2 s |
| Haymaker | Offensive | Strength | 36 | 1.6 s |
| Guard | Defensive, everyone has it | None | 2 | 1.5 s |
| Parry | Defensive | None | 2.5 | 1.5 s |
| Iron guard | Defensive | None | 3 | 1.5 s |
| Stone skin | Defensive | None | 4 | 1.5 s |
| First aid | Healing, everyone has it | None | 0 (only gets the downed up) | 1.5 s |
| Bandage | Healing | Wisdom | 7.5 | 1.5 s |
| Field medicine | Healing | Wisdom | 12 | 1.5 s |
| Mending touch | Healing | Charisma | 18 | 1.5 s |
| Taunt | Support, everyone has it | None | 10 seconds, 7 tiles | 5 s |
| Goad | Support | None | 14 seconds, 9 tiles | 6 s |
| War cry | Support | None | 18 seconds, 11 tiles | 7 s |
| Embolden | Buff to Strength | Charisma | 4 points, 15 seconds, 7 tiles | 5 s |
| Quicken | Buff to Dexterity | Charisma | 4 points, 15 seconds, 7 tiles | 5 s |
| Fortify | Buff to Constitution | Wisdom | 4 points, 15 seconds, 7 tiles | 5 s |
| Clarity | Buff to Intelligence | Wisdom | 4 points, 15 seconds, 7 tiles | 5 s |
| Insight | Buff to Wisdom | Charisma | 4 points, 15 seconds, 7 tiles | 5 s |
| Inspire | Buff to Charisma | Wisdom | 4 points, 15 seconds, 7 tiles | 5 s |
| Shadow walk | Sneak | None | +10 stealth, 25 seconds | 2 s |
| Vanish | Sneak | None | +14 stealth, 30 seconds | 2 s |

First aid takes 3 uses to get someone up.

**Stealth**

- Stealth is Dexterity × 0.75 + Intelligence × 0.25, and perception is Wisdom. Sneaking adds its
  power to stealth and takes walking down to 70%.
- A roll next to someone (1.5 tiles) notices them with a chance of 115%, plus 4% for each point
  perception is above stealth, kept from 5% to 95%. Further off it is that times the cube of how far
  inside sight they are, down to nothing at 10 tiles.
- Each enemy rolls again after 2 seconds, or on coming 2 tiles closer. A team forgets whom it
  noticed once they have been out of its sight for 3 seconds.
- For an average hero with Shadow walk against a DPS villain the chance is 51% next to them, 18%
  at 4 tiles and 5% at 6. A scout with Dexterity 14 and Shadow walk has 39%, 14% and 4%.

Costs are for each attack, each hit blocked and each use of healing or support. Those marked * take Focus,
and the rest Stamina:

| Ability | Cost | Ability | Cost |
| --- | --- | --- | --- |
| Basic strike | 8 | Guard | 4 |
| Jab | 10 | Parry | 5 |
| Punch | 20 | Iron guard | 6 |
| Shock palm * | 36 | Stone skin * | 8 |
| Haymaker | 64 | First aid | 8 |
| Bandage * | 12 | Field medicine * | 18 |
| Mending touch * | 27 | Taunt * | 8 |
| Goad * | 12 | War cry * | 18 |
| Each buff * | 10 |  |  |

The most Stamina is 10 for each point of the average of Strength, Dexterity and Constitution, and
0.6 for each point comes back a second. The most Focus is 40 for each point of the average of
Intelligence, Wisdom and Charisma. Health takes 24 hours of agency time to come back from nothing
to full, and Focus is full again once a mission is over.

A buff's points are for a stat of 10, rounded to a whole number. Friends are buffed only with an
enemy within 10 tiles.

An offensive power is damage a hit, a healing one health restored a second, and a defensive one
multiplies the chance of avoiding a hit, to a most of 75%. Heroes have 1 to 3 abilities besides the
basic ones. The stronger of two
attacks hits harder while it can be paid for, and the cheaper does more over a long fight.

**Calls**

- A real second is an in-game minute, and fast forward is 5 or 20 times that.
- Calls arrive every 4 to 10 hours (less with Chaos), one to three at a time, with at most 6 open. That
  is about 7 or 8 a day at 50 Chaos. Harder calls last longer and are rarer:

| Difficulty | 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- |
| Lasts (hours) | 2 | 4 | 8 | 16 | 24 |
| Chance (weight) | 8 | 5 | 3 | 2 | 1 |

- No time passes during a mission, for now.
- Calls go up to the agency's size, and higher Chaos makes the harder of those more likely. At most
  2 in 100 are beyond it, mostly by one, whatever the Chaos (`game/config/agency.lua`). Such a call costs
  nothing to ignore, and does not come back.
- Difficulty sets the size of each incident too (`game/config/mission.lua`):

| Difficulty | 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- |
| Rooms | 3 | 3 to 4 | 4 to 5 | 4 to 6 | 5 to 6 |
| Villains, at most, besides a boss | 3 | 5 | 7 | 9 | 12 |

  In the bedroom, a difficulty 1 incident has one or two villains instead (`smallAgencies`).

- A mission is failed if the squad goes down, or if its single incident is lost.
- A squad is at most 4.

**The agency**

| | Starts | Changes |
| --- | --- | --- |
| Money | 500 | A won mission pays 100 × difficulty². Hiring costs 300, and a wage is 50 a day. |
| Heroes | 1, a DPS or a tank | The Quarters limit how many |
| Upgrades | All at level 0 | Costs, times and effects in `game/config/headquarters.lua` |
| Building | Size 1, the bedroom | Moving to sizes 2 to 5 costs 1000, 4000, 10000 and 25000, takes 1, 2, 3 and 5 days, and needs 3, 6, 9 and 12 upgrade levels |
| People for hire | 20 | Someone new every 1 to 3 days, to a most of 40 |
| Hope, 0 to 100 | 50 | Won +2 × difficulty, failed −4 × difficulty, ignored −2 × difficulty |
| Chaos, 0 to 100 | 50 | Won −2 × difficulty, failed +4 × difficulty, ignored +2 × difficulty |

Stakes are built (`ARCHITECTURE.md`; numbers in `game/config/stakes.lua` and `game/config/agency.lua`). Charisma does
not affect Hope gains yet.
