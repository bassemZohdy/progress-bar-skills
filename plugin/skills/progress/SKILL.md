---
name: progress
description: Analyse a project and show three progress bars with sub-sections - 1 PLAN (how much of the current plan is done), 2 DOCS (what the documentation describes that is built, planned or not planned yet) and 3 POTENTIAL (what the project could achieve beyond its documentation). Use for /progress [--show] [--prospect [<focus>]] [--depth N], or when the user asks how far a project is, what is documented but not planned, a gap analysis between docs, plan and code, or what the project could become. Keeps its capability map in PROGRESS.md so the bars stay comparable between runs; writes no other file. Ships no script - the agent counts and draws the bars from the rules of the skill.
license: MIT
compatibility: Ships no script, so no shell is required. The agent counts and draws the bars from the rules of the skill. No network, unless an issue tracker is asked for as the plan.
metadata:
  argument-hint: "[--show] [--prospect [<focus>]] [--depth N]"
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
- **Writes:** only `PROGRESS.md` in the project root (the capability map). Never edits the plan, the docs, the changelog or code, and never commits. A changed `PROGRESS.md` is the user's to commit.
- No network, and no build or test runs, unless the user asks. Evidence is a path you read, not a command you ran.

## Arguments

| Call | Does |
|---|---|
| `/progress` | Analyse, create or update `PROGRESS.md`, show the bars, report |
| `/progress --show` | Show the bars from the current files. No analysis, no write. Without `PROGRESS.md` only bar 1 has data; with a transcribed `## Plan` section, bar 1 is as old as `Updated:`, say so |
| `/progress --prospect [<focus>]` | As `/progress`, and also look for new prospects (optionally only about `<focus>`) even though the map already has some |
| `--depth N` | Levels of sub-sections to show (default 2) |

## Steps

1. **Find the map.** `PROGRESS.md` in the repository root (`git rev-parse --show-toplevel`, else the current folder). Missing: this is a first run, do steps 2 to 5 in full. Present: read it whole first; steps 3 and 4 then follow "Updating an existing map".
2. **Name the plan sources** on the map's `Plan:` line. A plan source is a Markdown file whose checkboxes are the plan: `TODO.md`, `ROADMAP.md`, a milestone file. Add `CHANGELOG.md` only when finished tasks leave the plan file and land there (the todo-skills flow: a `TODO.md` that starts with `# Active Backlog`); otherwise finished work would count twice. Leave out files that merely restate the plan (a plan doc that explains the tasks of `TODO.md`).
   - **A plan that is not checkboxes** (a ledger with `status:` fields, a table, a tracker export): write `- Plan: none` and transcribe the plan into a `## 🗺️ Plan` section of the map. Its first line is `Transcribed from <file>`; then one checkbox per work item with the plan's own ID in bold, under `###` headings that follow the plan's own grouping (milestone, priority, status). Markers: `[x]` done, `[/]` in progress, `[!]` blocked, failed or timed out, `[-]` cancelled, `[ ]` anything else. Rewrite that section from the plan on every run; it is a snapshot, the plan file stays the truth. A file that tracks its work items by status fields is this case even when it also holds checkboxes (sub-task lists inside each item): the work item is the unit, not its checkboxes.
   - **The current cycle** is what the plan file holds now, not an archive of earlier work (`TODO-ARCHIVE.md`, released changelog sections). When every item in it is finished, bar 1 reads 100% with "nothing open": report that as "nothing open is planned", not as the project being finished.
   - **No plan at all:** write `- Plan: none` and no Plan section. Bar 1 then reads "no plan found"; say so, and do not invent a plan.
   - **An issue tracker** is a plan source only when the user asks for it, since it needs the network. Write `- Plan: none` and transcribe its issues by hand as above, one `**<tracker ID>**` task per issue under a heading per milestone: open `[ ]`, closed `[x]`, closed as not planned `[-]`.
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
5. **Write `PROGRESS.md`** in the format below and set `Updated:` to today. Then read it once more against the table of the format: every item line has its marker, ID, size and title, every Documented item its `Source:`, every `[x]` its `Evidence:`, every `[>]` its `Plan:`, every prospect its `Why:`, no ID appears twice and every cited path exists. Fix what is wrong before going on.
6. **Draw the bars** by the rules of "Drawing the bars" below and print them in a code block. Do not restyle them: the same files must give the same rows on the next run.
7. **Report**, below the bars and in at most 16 lines (blank lines not counted):
   - What changed since the last run (items that moved stage, items added), or "first analysis", and any documentation you skipped.
   - **Not planned yet:** the largest `[ ]` documented items, up to 5 (equal sizes in ID order), as `ID · title · source`.
   - **Prospects:** the largest open ones, up to 5, as `ID · title · why` in a few words.
   - One line that bar 3 is an estimate and that the user can drop any item by marking it `[-]`.
   - If a planning command exists in this session and fits this project's plan format (for example `/todo-add <title> --ref <source>` for a todo-skills backlog), name it once. Do not plan, document or build anything yourself.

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
| Paths | `Source:` and `Evidence:` hold paths relative to the map, comma-separated, with an optional `#anchor` or `:line`. A path that does not exist is a mistake in the map: correct it, or move the marker of the item |
| IDs | `DOC-NNN` and `IDEA-NNN`, three digits or more, the next free number. An ID is never reused, renumbered or deleted |

A prospect may be `[>]` or `[x]` while it stays under Prospects: planned or built, yet still in no document. That is a documentation gap worth a line in the report.

## Updating an existing map

The map is the memory that keeps bars 2 and 3 comparable between runs. Change it as little as the evidence requires.

- Keep every item, ID, area and size. Change a size only when the user asks.
- Re-check each `[ ]` and `[>]` item against the plan sources and the code, and that the `Evidence:` paths of each `[x]` item still exist; move the marker when the evidence changed, in either direction. A planned item whose plan item is finished: verify in the code, then mark it `[x]`.
- Add a `DOC-` item for each capability the docs gained since `Updated:`.
- A Documented item whose source text is gone: cite the new source; when no document mentions it any more, mark it `[-]` with `Note: no longer documented, <date>`.
- A prospect that a document now mentions moves to `## Documented` under the same area, keeps its `IDEA-` ID and gains `Source:`.
- An item the user dropped (`[-]`, by hand or by telling you) stays dropped. Mark, never delete.
- New prospects only with `--prospect`.

## Drawing the bars

No script comes with this skill: you count and you draw. Print one row per bar and, two blanks further in for each level, one row per sub-section down to the depth asked for (2 unless `--depth` says otherwise), the bar as one unbroken run of cells:

```text
1 PLAN       ███████████▒▒▒▒▒▒▒▒▒▒▒▒▒   45%  9/20 tasks done
2 DOCS       ████████████▒▒▒▒▒░░░░░░░   50% built · 19% planned · 31% not planned · 4 items
3 POTENTIAL  ████████▒▒▒░░░░░········   33% built · 13% planned · 21% not planned · 33% not documented · 6 items
```

(An example with made-up numbers: weights 8, 3 and 5 in bar 2, plus 8 of prospects in bar 3.)

The root row of bar 1 ends with its counts, as `6/10 tasks done · 1 active · 1 blocked`. A sub-section row has 24 cells for everything under it, nested sub-sections included, then the percentage done or built, then its counts: `1/3 · 1 active` under bar 1, `0 built · 2 planned · 1 not planned` under bars 2 and 3 (the built count always, the others when they are not zero), with `· 1 prospect` under bar 3. In bars 2 and 3 the cells and the percentages are weighted by size, while the counts are numbers of items. A root row with every task done ends with `· nothing open`. A bar with nothing to count has no cells: print its name and the reason, `1 PLAN  no plan found`, or `2 DOCS  not analysed yet: PROGRESS.md is missing, run /progress`, and the same for bar 3.

Above the rows print `PROGRESS  <name of the project folder>  (map updated <the Updated: date>)`. Under the last row print the key and one line of what the bars count:

```text
█ done or built   ▒ planned   ░ documented, not planned   · prospect, not documented
Plan counts tasks. Docs and Potential count capabilities weighted by size (S 1, M 2, L 3, XL 5). Potential is an estimate.
```

- A bar is 24 cells, in stage order: `█` done or built, `▒` planned (in bar 1: every task not done), `░` documented and not planned, `·` prospect.
- Cells: each stage's share is its weight × 24 ÷ the total weight (bar 1: task counts; bars 2 and 3: sizes S 1, M 2, L 3, XL 5, no size 2). Round every share down, then hand out the cells still missing one at a time to the stages with the largest remainders, the earlier stage on a tie. A stage that is not empty and got no cell takes one from the stage with the most (the earlier one on a tie).
- Percentages: the same calculation with 100 in place of 24, so they add up to 100.

Bar 1 counts leaf tasks: a checkbox without checkbox children, `[x]` done, `[/]` active, `[!]` blocked, `[-]` cancelled and not counted, with everything under it, anything else open; checkboxes inside code fences are ignored; each `[Unreleased]` changelog entry counts as one finished task, or as the leaf IDs after its `Includes:`. Sub-sections of bar 1 are lanes (`Lane:`; in a backlog that starts with `# Active Backlog` a root without one is in `main`), else the heading above the task, else the name of the plan file; then the root tasks that have children. The changelog entries are not spread over them: they are one sub-section of their own, `shipped (unreleased)`, after the others.

### Counting with a shell

Nothing here needs a shell. When you have one, these three commands check your count on a large plan or map. They are examples, not part of the skill: they read plain lists (`-`, `*` or `+` bullets, fences of three backticks or tildes), and where a number differs from the rules above, the rules decide.

```bash
# Bar 1: the leaf tasks of a checkbox plan file. A parent with checkbox children is not counted,
# and neither is a cancelled task with everything under it.
awk '/^[ \t]*(```|~~~)/ { fence = !fence } fence { next }
  match($0, /^[ \t]*[-*+] \[.\] /) { ind = RLENGTH; if (cut && ind > cut) next; cut = 0
    if (n && ind > last) leaf[n] = 0; n++; mk[n] = tolower(substr($0, ind - 2, 1)); leaf[n] = 1; last = ind
    if (mk[n] == "-") cut = ind }
  END { for (i = 1; i <= n; i++) if (leaf[i] && mk[i] != "-") { all++; c[mk[i]]++ }
        print c["x"] + 0 " of " all + 0 " leaf tasks done, " c["/"] + 0 " active, " c["!"] + 0 " blocked" }' TODO.md

# Bar 1: the tasks of the changelog not released yet. An entry is one task, or the leaf IDs after
# its Includes: (an ID that another ID of the list continues, as A-1.1 by A-1.1.2, is a parent).
# The list is the IDs that follow the word, up to the first word that is not an ID (FEAT-001.2).
awk 'function tasks(s,   w, id, seen, m, n, i, j, t, k, leaf) {
    while (!n && match(s, /[Ii]ncludes:/)) { s = substr(s, RSTART + RLENGTH); m = split(s, w, /[ \t,;]+/)
      for (i = 1; i <= m; i++) { t = w[i]; gsub(/^[`*]+|[.`*]+$/, "", t)
        if (t == "" || t == "and") continue
        if (t !~ /^[A-Za-z][A-Za-z0-9]*-[0-9]+(\.[0-9]+)*$/) break
        if (!(t in seen)) { seen[t] = 1; id[++n] = t } } }
    for (i = 1; i <= n; i++) { leaf = 1; for (j = 1; j <= n; j++) if (index(id[j], id[i] ".") == 1) leaf = 0; k += leaf }
    return k ? k : 1 }
  { sub(/\r$/, "") } /^[ \t]*(```|~~~)/ { fence = !fence; next } fence { next }
  /^#/ || /^[-*+] / { if (cur != "") { total += tasks(cur); cur = "" } }
  /^## \[?Unreleased\]?/ { on = 1; next } /^## / { on = 0 }
  on && /^[-*+] / { e++; cur = $0; next } on && cur != "" && /^[ \t]+[^ \t]/ { cur = cur " " $0 }
  END { if (cur != "") total += tasks(cur); print total + 0 " tasks in " e + 0 " unreleased entries" }' CHANGELOG.md

# Bars 2 and 3: the items of the map by section and marker, with their weight (S 1, M 2, L 3, XL 5).
awk '/^[ \t]*(```|~~~)/ { fence = !fence } fence { next }
  /^## / { sec = ($0 ~ /Prospects/ ? "prospects" : ($0 ~ /Documented/ ? "documented" : "")) }
  sec != "" && /^- \[.\] \*\*/ { m = substr($0, 4, 1); split($0, f, " · "); w = (f[2] == "S" ? 1 : f[2] == "L" ? 3 : f[2] == "XL" ? 5 : 2); k = sec " [" m "]"; cnt[k]++; sum[k] += w }
  END { for (k in cnt) print k ": " cnt[k] " items, weight " sum[k] }' PROGRESS.md
```
