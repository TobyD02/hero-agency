# Hero Agency

A hero agency management and tactics game in Lua (LuaJIT) on LÖVE 11.5.
Read `docs/DESIGN.md` before building a feature and `docs/ROADMAP.md` for what comes next.
`docs/IDEAS.md` holds the original rough notes.

## Commands

- Run the game: `love .`
- Run tests: `luarocks --lua-version=5.1 --tree=lua_modules test` (first time, add `--prepare` to install).
- Check types and annotations: `scripts/check.sh` (needs `lua-language-server` and `jq`).
  `README.md` lists the type stubs it expects.

## Layout

- `core/`: engine code, reusable in any game
- `game/`: this game, built on `core/`; `main.lua` loads its scenes
- `lib/`: third-party code, not edited by us
- `spec/`: busted tests, mirroring the source paths, in files ending `_spec.lua`
- `constants.lua`: game constants; `assets/`: art

Dependencies go one way: `game` → `core` → `lib`. `core/` never requires `game/` or `constants.lua`.
Read `docs/ARCHITECTURE.md` before adding a module or changing how scenes and nodes work.

## Rules

- Lua conventions are in `.claude/rules/lua.md`.
- Run `scripts/check.sh` before saying work is done. It must print `check: ok`.
- Run the tests before saying work is done. Tests run without LÖVE, so they can't call `love.*`.
- For anything visible, run the game, or say that you haven't.
- Update `docs/ARCHITECTURE.md` in the same change when structure or behaviour it describes changes.

## Sessions

- Suggest `/clear` when a task is finished (merged or handed over) or the next one is unrelated.
  First make sure anything worth keeping is in the docs or committed.
- Before suggesting `/clear`, or when the user says they are about to, rewrite `## Now

- Milestone 5 (combat, drag select) is in the `feat/combat` PR (#9).
- Next, once it is merged: milestone 6, health and resupply (`docs/ROADMAP.md`, `docs/DESIGN.md`).
- Then milestone 7, actions: settle the proposed details in `docs/DESIGN.md` with the user first.
