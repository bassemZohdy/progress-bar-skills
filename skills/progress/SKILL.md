---
name: progress
description: Analyse a project and show three progress bars with sub-sections - 1 PLAN (how much of the current plan is done), 2 DOCS (what the documentation describes that is built, planned or not planned yet) and 3 POTENTIAL (what the project could achieve beyond its documentation). Use for /progress [--show] [--prospect [<focus>]] [--html [<path>]] [--history] [--rollup <folder>...] [--check] [--depth N] [--ascii] [--items], or when the user asks how far a project is, what is documented but not planned, a gap analysis between docs, plan and code, or what the project could become. Keeps its capability map in PROGRESS.md so the bars stay comparable between runs; writes no other file, except the status page with --html.
license: MIT
compatibility: Needs bash and awk for the bars (Git Bash on Windows); without them the agent draws the bars by hand. --history also needs git. No network, unless an issue tracker is asked for as the plan.
metadata:
  argument-hint: "[--show] [--prospect [<focus>]] [--html [<path>]] [--history] [--rollup <folder>...] [--check] [--depth N] [--ascii] [--items]"
---

# /progress

Three bars, each a wider horizon than the one before, each split into sub-sections:

| Bar | Question | Counted from | Unit |
|---|---|---|---|
| **1 PLAN** | How much of what we planned is done? | The plan files (a `TODO.md` task tree, a roadmap, the `[Unreleased]` changelog section), live on every run | Leaf task |
| **2 DOCS** | How much of what the docs describe is built, planned, or **not planned yet**? | `## Documented` in `PROGRESS.md` | Capability, weighted by size |
| **3 POTENTIAL** | How much could this project achieve, and how much of that is **not documented yet**? | `## Documented` plus `## Prospects` in `PROGRESS.md` | Capability, weighted by size |

Bar 1 is a count, bar 2 is an extraction you can cite line by line, bar 3 is your estimate. Say so when you report; never present bar 3 as a measurement.

## Files

- **Reads:** `README.md`, `docs/`, other documentation, the plan files, `CHANGELOG.md`, and the source and tests needed to verify what is built.
- **Writes:** only `PROGRESS.md` in the project root (the capability map), and with `--html` the status page. Never edits the plan, the docs, the changelog or code, and never commits. A changed `PROGRESS.md` is the user's to commit.
- No network, and no build or test runs, unless the user asks. Evidence is a path you read, not a command you ran.

## Arguments

| Call | Does |
|---|---|
| `/progress` | Analyse, create or update `PROGRESS.md`, show the bars, report |
| `/progress --show` | Show the bars from the current files. No analysis, no write. Without `PROGRESS.md` only bar 1 has data; with a transcribed `## Plan` section, bar 1 is as old as `Updated:`, say so |
| `/progress --prospect [<focus>]` | As `/progress`, and also look for new prospects (optionally only about `<focus>`) even though the map already has some |
| `/progress --html [<path>]` | As `/progress`, and after the report write the status page (rule below). With `--show` only the page is written, not the map |
| `/progress --history [--daily] [--limit N]` | Show the bars over time and nothing else: no analysis, no write. Run `bash "<this skill's folder>/scripts/progress-history.sh" [--daily] [--limit N] <absolute path of PROGRESS.md>` and print its output unchanged in a code block (it needs git and takes about a second per commit, so say so before a long run and prefer `--daily` on a busy repository). Then at most three lines on what moved: which bar grew, where the scope grew (more items) rather than the progress, and any drop. Comment only on the numbers a row prints, the percentage and the count of each bar. Read nothing off the cells: a bar there is 12 cells wide, so a cell can move by rounding alone, and the planned, not-planned and prospect shares are not printed; do not mention them. Do not invent a cause the commits do not show |
| `/progress --rollup <folder>...` | Show several projects side by side and nothing else: no analysis, no write, in none of them. Run `bash "<this skill's folder>/scripts/progress-rollup.sh" <folders or maps, as absolute paths>` and print its output unchanged in a code block. Then at most three lines: which project is furthest behind its plan, which have no map yet (their plan is counted by the default rules and may be wrong for a plan that is not a checkbox list), and that `/progress` run inside a project maps it. Do not analyse the other projects unless asked. Of the renderer's flags it takes only `--ascii` and `--width N` |
| `/progress --check` | Run the format check of the map and print its lines. No write. With `--strict` (passed to the script) a warning fails the check too, as a CI step would want |
| `--depth N`, `--ascii`, `--items` | Passed to the renderer: levels of sub-sections (default 2), ASCII bars for terminals without block characters, and the tasks and capabilities listed under each sub-section (use it when the user asks what is behind a bar) |

## Steps

1. **Find the map.** `PROGRESS.md` in the repository root (`git rev-parse --show-toplevel`, else the current folder). Missing: this is a first run, do steps 2 to 5 in full. Present: read it whole first; steps 3 and 4 then follow "Updating an existing map".
2. **Name the plan sources** on the map's `Plan:` line. A plan source is a Markdown file whose checkboxes are the plan: `TODO.md`, `ROADMAP.md`, a milestone file. Add `CHANGELOG.md` only when finished tasks leave the plan file and land there (the todo-skills flow: a `TODO.md` that starts with `# Active Backlog`); otherwise finished work would count twice. Leave out files that merely restate the plan (a plan doc that explains the tasks of `TODO.md`).
   - **A plan that is not checkboxes** (a ledger with `status:` fields, a table, a tracker export): write `- Plan: none` and transcribe the plan into a `## 🗺️ Plan` section of the map. Its first line is `Transcribed from <file>`; then one checkbox per work item with the plan's own ID in bold, under `###` headings that follow the plan's own grouping (milestone, priority, status). Markers: `[x]` done, `[/]` in progress, `[!]` blocked, failed or timed out, `[-]` cancelled, `[ ]` anything else. Rewrite that section from the plan on every run; it is a snapshot, the plan file stays the truth. A file that tracks its work items by status fields is this case even when it also holds checkboxes (sub-task lists inside each item): the work item is the unit, not its checkboxes.
   - **The current cycle** is what the plan file holds now, not an archive of earlier work (`TODO-ARCHIVE.md`, released changelog sections). When every item in it is finished, bar 1 reads 100% with "nothing open": report that as "nothing open is planned", not as the project being finished.
   - **No plan at all:** write `- Plan: none` and no Plan section. Bar 1 then reads "no plan found"; say so, and do not invent a plan.
   - **An issue tracker** is a plan source only when the user asks for it, since it needs the network. For GitHub, with the `gh` CLI signed in, write `- Plan: none` and replace the map's `## Plan` section with the output of:
     `gh issue list --state all --limit 500 --json number,state,stateReason,milestone,title --jq '.[] | [.number, .state, (.stateReason // ""), (.milestone.title // ""), .title] | @tsv' | bash "<this skill's folder>/scripts/issues-to-plan.sh"`
     It groups the issues by milestone as `**GH-<number>**` tasks: open `[ ]`, closed `[x]`, closed as not planned `[-]`. A failed run (gh not signed in or offline, no issues, a line it cannot read) prints no section and exits 1: report its error and keep the section the map had. Narrow the list with gh's own filters (`--milestone`, `--label`) when the user names a cycle, and raise `--limit` when the tracker holds more issues than that. Another tracker: transcribe by hand as above.
3. **Documented pass** (bar 2). Read `README.md`, everything under `docs/`, and any spec, ADR, design or API description the repository holds; list on the `Docs:` line what you read. When the documentation is too large to read whole, read the README and each index page first, then every area's main page, and say in the report which paths you skipped. Extract **capabilities** (below) and give each a stage by evidence, not by what the docs claim:
   - `[x]` built: code that implements it exists, and a test, a changelog entry or a release shows it works. A stub, a flag that does nothing or a "coming soon" page is not built. Record `Evidence:` paths: the test or the narrowest file that proves it, with `:line` in a large file, not the same two files for every item. A changelog entry alone is the weakest proof; add `Note: changelog only`.
   - `[>]` planned: not built, and an open item of a plan source covers it. Record `Plan:` with that item's ID or text.
   - `[ ]` documented, not planned: neither. These are the gap bar 2 exists to show. Written but shown to work by nothing (no test, no recorded run) is also `[ ]`, with `Note: written, unverified`: the missing work is the proof.
   - In a repository whose product is instructions (skills, prompts, runbooks), the instruction file is the implementation. It counts as built when a test, a recorded run or a changelog entry shows the instruction was exercised.
   - A capability the docs call experimental or unconfirmed is still a documented capability; its stage follows the evidence.
4. **Prospect pass** (bar 3), on a first run and with `--prospect`. Propose what the project could achieve that no document mentions, each grounded in something the repository already has. Look at: modules and extension points that do more than the product exposes; data the project already holds; what users of comparable tools expect and this one lacks; adjacent audiences, platforms and integrations; the natural next step of each documented area. Rules:
   - Every prospect has a `Why:` that names a concrete anchor in this repository (a file, a module, a documented capability) and what it makes possible. No anchor, no prospect.
   - A prospect is a new capability. Chores, refactors, tests, bug fixes and "more docs" are not prospects.
   - Search the docs before adding one: if any document describes it as something the project does or will do, it is a Documented item, not a prospect. A passing mention of a related file or field does not make it documented. Something the docs name as a non-goal is not proposed.
   - First run: 5 to 12, the strongest only, no padding. `--prospect`: at most 5 new ones. Never re-propose an item marked `[-]`.
   - Put each under the area it extends, or a new area when it opens one.
5. **Write `PROGRESS.md`** in the format below, set `Updated:` to today, and run the check. Fix every `FAIL` before going on; look at each `WARN` and act on the ones that are right.
6. **Render.** Run the script next to this file and print its output unchanged in a code block:
   `bash "<this skill's folder>/scripts/progress.sh" [--depth N] [--ascii] [--items] <absolute path of PROGRESS.md>` (in Claude Code the folder is `${CLAUDE_SKILL_DIR}`; on Windows use Git Bash). Check with the same script and `--check`. Do not recompute or restyle its numbers.
7. **Report**, below the bars and in at most 16 lines (blank lines not counted):
   - What changed since the last run (items that moved stage, items added), or "first analysis", and any documentation you skipped.
   - **Not planned yet:** the largest `[ ]` documented items, up to 5 (equal sizes in ID order), as `ID · title · source`.
   - **Prospects:** the largest open ones, up to 5, as `ID · title · why` in a few words.
   - One line that bar 3 is an estimate and that the user can drop any item by marking it `[-]`.
   - If a planning command exists in this session and fits this project's plan format (for example `/todo-add <title> --ref <source>` for a todo-skills backlog), name it once. Do not plan, document or build anything yourself.

## The status page (`--html`)

The script prints the page; you put it in a file, without ever leaving a broken or empty page behind.

1. **Path.** The `<path>` the user gave; else `docs/progress.html` when the project has a `docs/` folder; else `progress.html` beside the map. Do not create a folder for the default; for a given `<path>` whose folder is missing, ask first.
2. **Write to a temporary file in the same folder, then rename.** Never redirect straight to the page:
   `bash "<this skill's folder>/scripts/progress.sh" --html <absolute path of PROGRESS.md> > <path>.tmp`
   When that command exits 0 and the file ends with `</html>`: `mv <path>.tmp <path>`. Otherwise remove `<path>.tmp`, keep the page that was there, report the error and stop there. Do not get the page another way, and do not try whether another way would work: not another script or a copy of this one, not a changed script, not a page written or finished by hand. You may say what you found and what would probably help; doing it is the user's decision.
3. **Say** where the page is, that it is a snapshot of this run (rerun `/progress --html` to refresh it) and that committing it is the user's choice. Do not paste the page into the reply.

The page shows what the script shows: nothing in it is yours to edit by hand.

## Capabilities

A capability is one thing the project does, or promises to do, that a reader of the docs would expect to work: a feature, a supported platform or integration, a guarantee ("works offline", "encrypted at rest"), a command, an API.

- Size it like a README feature bullet. Merge the same capability stated in several documents into one item and cite the clearest source.
- Split a capability that is partly built into the built part and the missing part, so every item has exactly one stage.
- Not capabilities: installation and contribution steps, history, licence, examples of a capability already listed, and anything the docs name as a non-goal. A supported host, platform or install channel is a capability (an integration); the steps to use it are not.
- Give every item a size, relative within the project: `S` an afternoon, `M` a few days, `L` weeks, `XL` a project of its own. Sizes weigh the bars 1, 2, 3 and 5; an item without a size counts as `M`.
- Aim for 10 to 40 documented items. With more, raise the granularity and group with nested headings rather than listing every option.

## PROGRESS.md

```markdown
# Progress Map

- Plan: TODO.md, CHANGELOG.md
- Docs: README.md, docs/
- Updated: 2026-11-27

## 📚 Documented

### Sync

- [x] **DOC-001** · M · Sync notes between two devices
  - Source: docs/sync.md#overview · Evidence: src/sync/client.ts, tests/sync.test.ts
- [>] **DOC-002** · L · Merge concurrent edits without losing text
  - Source: docs/sync.md#conflicts · Plan: FEAT-004.2
- [ ] **DOC-003** · L · End-to-end encryption of synced notes
  - Source: docs/sync.md#encryption

#### Sharing

- [ ] **DOC-004** · M · Read-only links to a note
  - Source: README.md#sharing

## 🔭 Prospects

### Sync

- [?] **IDEA-001** · XL · Shared notebooks for teams
  - Why: the change log (src/sync/log.ts) already records an author for every edit
```

| Part | Rule |
|---|---|
| Header lines | `- Plan:` comma-separated plan sources, relative to the map, or `none`. `- Docs:` what the documented pass read. `- Updated:` the date of the last analysis |
| Sections | Two `##` sections whose headings contain `Documented` and `Prospects`, in that order. Before them, only when the plan is not in checkbox form (step 2), a `##` section whose heading contains `Plan`: plain checkbox tasks (`- [x] **TASK-1** title`, nested by indentation) under `###` group headings, counted into bar 1 |
| Sub-sections | `###` headings are areas, deeper headings (`####`) nest inside them. The same area name under both sections is one sub-section of bar 3. Items before the first `###` fall under `General` |
| Item | `- [m] **ID** · SIZE · title` at the start of a line, the parts separated by ` · ` |
| Markers | `[x]` built · `[>]` planned · `[ ]` documented, not planned (Documented only) · `[?]` prospect, not documented (Prospects only) · `[-]` dropped: kept in the file, counted nowhere |
| Detail lines | Indented, `Key: value`, several on one line separated by ` · `. `Source:` (every Documented item), `Evidence:` (every `[x]`), `Plan:` (every `[>]`), `Why:` (every prospect), `Note:` (free) |
| Paths | `Source:` and `Evidence:` hold paths relative to the map, comma-separated, with an optional `#anchor` or `:line`. The check warns about a path that does not exist |
| IDs | `DOC-NNN` and `IDEA-NNN`, three digits or more, the next free number. An ID is never reused, renumbered or deleted |

A prospect may be `[>]` or `[x]` while it stays under Prospects: planned or built, yet still in no document. That is a documentation gap worth a line in the report.

## Updating an existing map

The map is the memory that keeps bars 2 and 3 comparable between runs. Change it as little as the evidence requires.

- Keep every item, ID, area and size. Change a size only when the user asks.
- Re-check each `[ ]` and `[>]` item against the plan sources and the code, and each `[x]` item's `Evidence:` paths (the check's `W1`); move the marker when the evidence changed, in either direction. `W3` names planned items whose plan item is finished: verify in the code, then mark them `[x]`.
- Add a `DOC-` item for each capability the docs gained since `Updated:`.
- A Documented item whose source text is gone: cite the new source; when no document mentions it any more, mark it `[-]` with `Note: no longer documented, <date>`.
- A prospect that a document now mentions moves to `## Documented` under the same area, keeps its `IDEA-` ID and gains `Source:`.
- An item the user dropped (`[-]`, by hand or by telling you) stays dropped. Mark, never delete.
- New prospects only with `--prospect`.

## Bars without the script

When bash or awk is missing, apply the same rules by hand and say that you did. Print one row per bar and sub-section in the script's layout, the bar as one unbroken run of cells:

```text
1 PLAN       ███████████▒▒▒▒▒▒▒▒▒▒▒▒▒   45%  9/20 tasks done
2 DOCS       ████████████▒▒▒▒▒░░░░░░░   50% built · 19% planned · 31% not planned · 4 items
3 POTENTIAL  ████████▒▒▒░░░░░········   33% built · 13% planned · 21% not planned · 33% not documented · 6 items
```

(An example with made-up numbers: weights 8, 3 and 5 in bar 2, plus 8 of prospects in bar 3.)

- A bar is 24 cells, in stage order: `█` done or built, `▒` planned (in bar 1: every task not done), `░` documented and not planned, `·` prospect.
- Cells: each stage's share is its weight × 24 ÷ the total weight (bar 1: task counts; bars 2 and 3: sizes S 1, M 2, L 3, XL 5, no size 2). Round every share down, then hand out the cells still missing one at a time to the stages with the largest remainders, the earlier stage on a tie. A stage that is not empty and got no cell takes one from the stage with the most (the earlier one on a tie).
- Percentages: the same calculation with 100 in place of 24, so they add up to 100.

Bar 1 counts leaf tasks: a checkbox without checkbox children, `[x]` done, `[/]` active, `[!]` blocked, `[-]` cancelled and not counted, anything else open; checkboxes inside code fences are ignored; each `[Unreleased]` changelog entry counts as one finished task, or as the leaf IDs after its `Includes:`. Sub-sections of bar 1 are lanes (`Lane:`), else the heading above the task, then the root tasks that have children.
