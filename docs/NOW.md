# Now

Where work stands, for the next session. Replaced rather than added to, and kept under 20 lines.

**Feature:** none under way. Next is Room to move and Groups, planned as one (`ROADMAP.md`, After the
MVP). Bigger battles wait for progression. Tuning, milestone 22, comes after, as bigger maps change it.

**Handover**

- Milestones 1 to 21 are built. Exploration and stealth (17 to 21) was changed after playtests: no sneak
  priority, reactions to being attacked, a minimap, a debug window for the campaign, and manual control
  of heroes (an Auto toggle and queued orders). Heroes explore within reach of a leader, and the last
  squad is chosen again; the user has not played those two yet.
- Its numbers are first guesses: `config/villains.lua`, `config/incident.lua`. Two new heroes given no
  orders lose about three in five difficulty 2 incidents in simulation.
- Hard calls come too often early on. The user wants this settled along with progression (`ROADMAP.md`,
  Missions sized to the agency), not by thresholds of Chaos and Hope now.
- Offered, unanswered: a taunted villain stops hitting heroes it passes (`game/incident/engaging.lua`).
