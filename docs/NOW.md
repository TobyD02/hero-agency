# Now

Where work stands, for the next session. Replaced rather than added to, and kept under 20 lines.

**Feature:** Exploration and stealth is being changed after a first playtest, in PR #85. Its plan is in
`docs/features/exploration-and-stealth/`. Next is Tuning, milestone 22 of `ROADMAP.md`, which also tells the sides
apart at a glance.

**Handover**

- Milestones 1 to 21 are built. Exploration and stealth (17 to 21) was tested by simulation, with
  little play by hand. Its numbers are first guesses: `config/villains.lua`, `config/incident.lua`.
- For Tuning: two new heroes given no orders lose about two in three difficulty 2 incidents.
- Hard calls come too often early on. The user wants this settled along with progression (`ROADMAP.md`,
  Missions sized to the agency), not by thresholds of Chaos and Hope now.
- Offered, unanswered: a taunted villain stops hitting heroes it passes (`game/incident/engaging.lua`).
