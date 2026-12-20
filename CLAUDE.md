# Hero Agency

A hero agency management and tactics game in Lua (LuaJIT) on LÖVE 11.5.
Read `docs/DESIGN.md` before building a feature and `docs/ROADMAP.md` for what comes next.
`docs/IDEAS.md` holds the original rough notes.

## Commands

- Run the game: `love .`
- Check types and annotations: `scripts/check.sh` (needs `lua-language-server` and `jq`).
  LÖVE type stubs are expected in `~/.local/share/love2d-library`.

## Layout

- `core/`: engine code, reusable in any game
- `game/`: this game, built on `core/`; `main.lua` loads its scenes
- `lib/`: third-party code, not edited by us
- `constants.lua`: game constants; `assets/`: art

Dependencies go one way: `game` → `core` → `lib`. `core/` never requires `game/` or `constants.lua`.
Read `docs/ARCHITECTURE.md` before adding a module or changing how scenes and nodes work.

## Rules

- Lua conventions are in `.claude/rules/lua.md`.
- Run `scripts/check.sh` before saying work is done. It must print `check: ok`.
- There are no tests yet. For anything visible, run the game, or say that you haven't.
- Update `docs/ARCHITECTURE.md` in the same change when structure or behaviour it describes changes.

## Git

- Work on a branch named `feat/`, `fix/` or `chore/` plus a short name.
- Branch only from an up-to-date `main`, never from another branch, unless the user allows it.
- Usually push and open a PR. Merge or commit to `main` locally only when the user says to.
