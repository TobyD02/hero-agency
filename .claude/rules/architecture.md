---
paths:
  - "**/*.lua"
---

# Architecture rules

Where things go is in `docs/ARCHITECTURE.md`. These say how to shape them.

- **One job per class.** If describing it needs "and", split it. A new system gets its own module
  rather than more methods on an existing class.
- **Add, don't edit.** Where we expect more of something (abilities, villain types, mission types,
  rooms), another one is new data or a new file, not another branch in a chain of `if`s.
- **Compose** parts rather than inherit. A subclass must work wherever its parent does.
- **Pass only what is needed**, and pass dependencies in where `core/` or a test needs it: game
  values, randomness, drawing, files.
- **Rules don't draw,** and they report events rather than applying consequences.
- **No abstraction until a second real use.** The exceptions are what is costly to change later
  (`docs/ROADMAP.md`, Long-term direction).

## Checked by `scripts/check.sh`

- A `.lua` file outside `lib/` and `spec/` is at most 400 lines. Split it by job, not to fit.
  Don't add exceptions to the script.
- `core/` requires neither `game/` nor `constants.lua`.
