# Hero Agency

A hero agency management and tactics game in Lua (LuaJIT) on LÖVE 11.5.
Read `docs/DESIGN.md` before building a feature and `docs/ROADMAP.md` for what comes next.
`docs/IDEAS.md` holds the original rough notes.

## Commands

- Run the game: `love .`
- Run tests: `luarocks --lua-version=5.1 --tree=lua_modules test` (first time, add `--prepare` to install).
- Check types, annotations, code rules and that this file has all its sections: `scripts/check.sh` (needs `lua-language-server` and `jq`).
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

- Lua conventions are in `.claude/rules/lua.md`, design rules in `.claude/rules/architecture.md`.
- Run `scripts/check.sh` before saying work is done. It must print `check: ok`.
- Run the tests before saying work is done. Tests run without LÖVE, so they can't call `love.*`.
- For anything visible, run the game, or say that you haven't.
- Update `docs/ARCHITECTURE.md` in the same change when structure or behaviour it describes changes.

## Sessions

- Suggest `/clear` when a task is finished (merged or handed over) or the next one is unrelated.
  First make sure anything worth keeping is in the docs or committed.
- Before suggesting `/clear`, or when the user says they are about to, rewrite the Now section for `/next`.
  Replace it, keeping only what still matters: at most 5 lines, pointing to docs rather than
  repeating them. Commit it with the branch's work if there is any.

## Technical debt

- When planning or coding you spot a problem that is out of scope, add one very brief line to
  `docs/TECHNICAL_DEBT.md` and mention it. Don't fix it in the current change.
- Problems your own change introduces are fixed, not logged. Features and ideas don't go there.
- Work through the list only when the user asks for a cleanup session.

## Git

- Work on a branch named `feat/`, `fix/` or `chore/` plus a short name.
- Branch only from an up-to-date `main`, never from another branch, unless the user allows it.
- Usually push and open a PR with `gh`. Merge or commit to `main` locally only when the user says to.

## Now

- Milestone 16, Cooldowns, is in a PR; its numbers are first guesses. 11 to 16 unplayed. Next: 17, Villain teams.
- Seen: villains split between heroes despite taunt. Since: range, cost, and only tanks start taunting.
- Offered, unanswered: a taunted villain stops hitting heroes it passes (`game/incident/engaging.lua`).
- Watch in play: cooldown lengths, healing in chunks, blocks, buffs, roles, taunt, healer spots, villain numbers.
- Saved heroes keep their setup, so a new buff is picked by hand. Levelling, team screens, zoom unconfirmed.
