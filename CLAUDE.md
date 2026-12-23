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

## Features

- A major feature is several milestones, run with `/feature` (`.claude/commands/feature.md`): the main
  session plans and reviews, and `worker` subagents build. This is a standing request to use them.
- Its plan is in `docs/features/<feature>/`, with a file for each milestone. Finished ones are only a
  record: don't read them for how the game is now.
- Ask the user the major questions before building, and decide small ones, listing them in the PR.
- A small change on its own needs no worker: make it on a branch and open a PR.

## Sessions

- `docs/NOW.md` says where work stands and hands over to the next session. `/next` reads it.
- Suggest `/clear` when a task is finished (merged or handed over) or the next one is unrelated.
  Never during a feature: the orchestrator's context is what holds it together.
- Before a PR into `main`, or when the user says they are about to clear, rewrite `docs/NOW.md` as it
  should read once merged. Keep only what still matters, pointing to docs rather than repeating
  them, and commit it with the branch's work.

## Technical debt

- When planning or coding you spot a problem that is out of scope, add one very brief line to
  `docs/TECHNICAL_DEBT.md` and mention it. Don't fix it in the current change.
- Problems your own change introduces are fixed, not logged. Features and ideas don't go there.
- Work through the list only when the user asks for a cleanup session.

## Git

- Work on a branch named `feat/`, `fix/` or `chore/` plus a short name.
- Branch only from an up-to-date `main`. The exception is a worker, which branches from its feature branch.
- Push and open a PR with `gh`. Only the user merges into `main`, unless they say to.
- A worker's PR is squashed into the feature branch by the orchestrator, without asking. A feature's
  PR goes into `main` with a merge commit, to keep a commit for each milestone. Other PRs are squashed.
