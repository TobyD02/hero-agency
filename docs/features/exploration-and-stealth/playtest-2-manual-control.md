# Playtest 2: manual control

**Goal:** the player can take over any hero, mostly to keep one alive who is low on health, without
ever having to.

**The user decided:** each hero has an **Auto** toggle, on by default. With it off they do only what the
player tells them. With it on, an order comes first and then they go back to auto. Orders can be
queued, worked through in turn, and then they go back to auto. Nobody retreats by themselves for being
low on health: that is left to the player.

**Done when**

Auto
- Off, a hero does nothing without an order: no priorities, reaction, following, exploring, sneaking,
  or acting in passing on a move. They stand and wait, so one sent out of a fight stays out. An enemy's
  taunt does not move them. They can still avoid hits, but not block unless attacking on an order.
- Turning it off stops at once what they were doing by themselves, finishing a step under way. An
  order they are on, and any queued, carry on. Turning it on changes no order either.
- Friends on auto treat them as anyone else, so a healer comes to a hurt hero who is waiting.
- A key (`t`) toggles it for the selected heroes: all off if any is on, or else all on. A small button on
  each hero's panel does it for that hero. The panel shows which it is, and "Waiting" for one with
  Auto off and nothing to do; the word under their name on the map says so too.
- Everyone starts each incident on auto. It is not saved.

Orders
- A new order: right click on a friend, up or down, has the selected heroes **treat** them: first aid
  if down, then healing until they are at full health. It works on oneself. It is over early if
  there is nothing more the healer can do, such as no healing ability or too little Focus, but not
  for a cooldown. A downed friend must be clickable. A right drag still pans.
- Shift with a click on the floor, a villain or a civilian, or with a right click on a friend, adds
  that order to the end of the queue. Without shift it replaces the order under way and the queue, as
  now. Shift click on a hero still changes the selection.
- An order that can no longer be done (target down or lost, civilian saved, no way there) is
  dropped, and the next one starts. One finished starts the next with no moment of auto between.
- A move queued for several heroes gives each their own tile, chosen when it starts if the one
  chosen before is taken by then.
- Going down clears the hero's orders and queue. One got up again keeps their Auto setting.
- Changing a priority does to the queue what it does now to the order under way.
- All of it works while paused.
- The orders of selected heroes show on the map: a line through the queued places in turn, with a mark on each.

Everything else about orders and auto stays as it is. The help at the bottom left has the new inputs.
`DESIGN.md` (who acts, orders, the panel), `ARCHITECTURE.md`, `ROADMAP.md` and this feature's
`README.md` are updated.

**Tests** for each rule above, and for: a hurt hero sent away with Auto off who waits, is healed by a
friend and does not go back to the fight; a queue of move, attack, treat; and an order while on auto.

**Likely files:** `unit.lua` (395 lines), `incident.lua` (389), `hero_panel.lua` (392),
`incident_view.lua` (387) and `incident_scene.lua` (395) are all near the 400 limit, so give the order
under way and the queue a class of their own, moving out of `unit.lua` what belongs there. Split by
job, not to fit. Also `orders.lua`, `behaviour.lua`, `healing.lua`, `picker.lua`, `controls.lua`,
`config/bindings.lua`.

**Out of scope:** retreating by themselves, villains, formations, changing how priorities work.

**Decisions**

- A hero with Auto off on an attack order hits only that target, not others in passing; on any order
  they still hit an enemy in the only way through.
- Stamina running short does not end a treat order, as it comes back.
- A treat order on a healthy friend still replaces what the hero was doing, and is then over.
- A queued move to a tile someone is on or bound for is accepted, and settled as it starts.
- Under their name "Waiting" goes before "Hidden"; their panel still says they are sneaking.
- A hero under a move order with nothing to do in passing now reads "Moving" in their panel, not "Waiting".
- A priority change drops treat orders, queued or under way, as it does attack and save orders.
