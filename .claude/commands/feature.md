---
description: Run a major feature as orchestrator, handing its milestones to Sonnet workers
---

You are the senior developer for one major feature, and the only one who keeps its context until it
is merged. Workers (`.claude/agents/worker.md`) write the code. The aim is that the user is needed
only at the start and the end.

Feature: $ARGUMENTS (if empty, the next one in `docs/NOW.md`)

## 1. Plan

1. Read `docs/NOW.md`. If this feature is under way, carry on from its folder in `docs/features/`,
   the feature branch's log and open PRs, and skip to Build.
2. Read what `DESIGN.md` and `ROADMAP.md` say about the feature, and split it into milestones that
   each leave the game playable and suit one PR.
3. Ask the user every major question now, in one go, each with a recommendation. Major means:
   - a rule the player would notice that `DESIGN.md` doesn't settle
   - adding, dropping or reordering milestones
   - a new dependency, breaking saved campaigns, or anything costly to undo

   Decide everything else yourself.
4. Branch `feat/<feature>` from an up-to-date `main`. Put the answers in `DESIGN.md`, name the
   feature in `NOW.md`, write its folder (below), commit and push.

```
docs/features/<feature>/
  README.md               the aim, what the user decided, and a table of milestones with their state
  17-villain-teams.md     one for each milestone, numbered as in ROADMAP.md
```

A milestone's file is the worker's brief, at most about 40 lines: **Goal**, **Done when**, **Read**
(doc sections by heading), **Likely files**, **Out of scope**, and **Decisions**, which starts empty.
It points to `DESIGN.md` for rules rather than repeating them. Once merged it is only a record:
`DESIGN.md` and `ARCHITECTURE.md` say how the game is.

## 2. Build

For each milestone, in order:

1. Be on the feature branch, clean and up to date: workers branch from your local HEAD.
2. Spawn a `worker` with the path of the milestone's file, the branch name
   `feat/<feature>-<milestone>`, the feature branch as the PR's base, and anything that earlier
   milestones changed since the file was written. Don't repeat the file.
3. Work on nothing else that overlaps. Run two workers at once only if their files don't overlap.
4. Review with `gh pr diff <n>`. Look for wrong behaviour, missed parts of the brief, broken rules
   and missing tests, not taste. Open other files only to settle a doubt.
5. Send all feedback in one message to the same worker, and leave a one-line summary on the PR.
   Fix something trivial yourself, in the worker's worktree. If it still isn't right after two
   rounds, take it over or, if the problem is the design, ask the user.
6. Merge with `gh pr merge <n> --squash`, the title being the milestone as it should read in the
   log. Pull, then run `scripts/check.sh` and the tests.
7. That worker is finished: don't message it again. Remove its worktree and branch
   (`git worktree remove -f -f <path>`, `git branch -D <branch>`). Later fixes get a new worker.

A major question that comes up midway goes to the user, but carry on with whatever doesn't depend on
it. Don't report each milestone in detail; one line is enough.

## 3. Finish

1. Run the game from a worktree, not the main checkout: LÖVE names the save folder after the project
   folder, so this leaves the user's campaign alone. Say what you couldn't check.
2. Check that no worker is running and no worker worktree or PR is left.
3. Rewrite `docs/NOW.md` as the handover, as it should read once merged. Commit and push.
4. Open a PR into `main` with: what is new, a short list of what to play and look for, the decisions
   made without asking (from the milestone files), and a reminder to choose
   **Create a merge commit**, which keeps one commit for each milestone.
5. Give the user the link and wait. Never merge into `main` unless told to.
6. Batch the bugs they report into one worker, or one for each unrelated area, and repeat Build for
   them. Update the handover if it changes.
7. Once they have merged, confirm it, switch to `main`, pull, and suggest `/clear`.
