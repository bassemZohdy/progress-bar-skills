---
name: progress
description: Show up to three approximate progress bars for a project - Plan (how much of the plan is done), Docs (how much of what the docs describe is built, planned or not planned) and, only on request, Vision (how far the project is from what its owner wants it to become). Use for /progress [--refresh] [--vision], or when the user asks how far a project is.
license: MIT
compatibility: Needs no script and no network. The agent reads the project files, counts and draws the bars itself.
metadata:
  argument-hint: "[--refresh] [--vision]"
---

# /progress

Up to three bars: **Plan**, **Docs**, and **Vision** (only on request). You do the reading, counting and thinking; nothing is installed or run.

- Every figure is approximate: write it with a tilde (~62%). A few percent of drift is fine.
- Sizes are the same everywhere: small = 1, medium = 2, large = 4. A share is weight over weight.
- Draw each bar as a row of block characters, any width (█ done or built, ▒ planned, ░ the rest), then the figures.

## Calls

- `/progress`: if saved results exist (the size tags and the Plan line below), show them with their as-of date (the oldest date) and do no new analysis: read only the file that holds them, not the plan or the code. With no saved results, calculate bars 1 and 2, show them with today as the as-of date, and offer bar 3.
- `/progress --refresh`: clear the saved results (overwrite the tags and the Plan line), rebuild bars 1 and 2 from scratch, show them. Never delete the saved vision section.
- `/progress --vision`: also show bar 3. A yes to your offer counts as the switch.

## Bar 1: Plan

Read the plan files the project has: a `TODO.md` tree, a roadmap, the unreleased part of the changelog. Tag each leaf task (one with no sub-tasks) by size; changelog entries count as finished leaves. Show finished weight over total weight. If there is no plan file, say "no plan found" and invent nothing.

> `- [x] Login page` (M) + `- [x] Email template` (S) + `- [ ] Token expiry` (S): done weight 3 of 4.
> `Plan  ███████░░░  ~75%`

## Bar 2: Docs

Read the docs. List the capabilities they describe: a capability is a feature a user could name, not a page or a line. Tag each by size and mark it **built** (the code has it), **planned** (not built, but in the plan files or marked as coming in the docs) or **not planned** (neither). Show the weighted share of each state.

> Search (M) built, Sync (L) planned, Offline mode (S) not planned: weight 2 + 4 + 1.
> `Docs  ██▒▒▒▒░  built ~29% · planned ~57% · not planned ~14%`

## Bar 3: Vision (estimate)

Only on request. Look for a vision section: a README section or a docs file under a clearly named heading such as "Vision".

- **Found:** read it.
- **Missing:** ask whether the user wants to describe the vision now; if not, stop here. If yes, interview with at most seven questions, one at a time, and stop as soon as the vision is clear. Show a short summary and save it (as `## Vision` in the README, or in the docs file the project uses) only after the user approves.

Then list what the vision needs beyond the documented capabilities (bar 2's list, or the saved tags), taking only what the vision text itself implies and adding no ideas of your own. Tag each by size and show three shares: built, documented but not built, not documented at all. Label the bar an estimate.

> `Vision (estimate)  ██▒▒░░░░  built ~25% · documented ~35% · not documented ~40%`

## Remembering sizes

If the docs have a natural place for it (a features table or a roadmap list), put a tag in the same cell or line as each capability's name, such as `Search (M · built · 2026-11-29)`, so later runs reuse it. Keep the Plan result as one line just above that table or list, such as `Plan ~67% · 2026-11-29`. Ask the user once per project before the first tag or Plan line; one yes covers both. Change nothing else in that file. A later run may update tags and the Plan line without asking again. Capabilities with no tag yet are sized and tagged on the next run.

If there is no such place, save nothing: every call then behaves like a first run.
