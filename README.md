# progress-bar-skills

A skill that lets a coding agent analyse a project and show how far it is, as three progress bars with sub-sections. Each bar looks at a wider horizon than the one before:

| Bar | Question it answers | Where the numbers come from |
|---|---|---|
| **1 PLAN** | How much of the current plan is done? | Counted live from the plan files: a `TODO.md` task tree, a roadmap, the `[Unreleased]` section of the changelog |
| **2 DOCS** | How much of what the documentation describes is built, planned, or **not planned yet**? | The agent reads the docs, extracts capabilities and verifies each against the code and the plan |
| **3 POTENTIAL** | How much could the project achieve, and how much of that is **not documented yet**? | The documented capabilities plus prospects the agent proposes, each anchored in something the repository already has |

```text
PROGRESS  notes-cli  (map updated 2026-11-20)

1 PLAN                        ██████████████▒▒▒▒▒▒▒▒▒▒   60%  6/10 tasks done · 1 active · 1 blocked
  sync                        ████████▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒   33%  1/3 · 1 active
    FEAT-004 Sync notes bet…  ████████▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒   33%  1/3 · 1 active
  main                        ▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒    0%  0/2 · 1 blocked
  shipped (unreleased)        ████████████████████████  100%  5/5

2 DOCS                        ██████▒▒▒▒▒▒▒▒▒░░░░░░░░░   26% built · 37% planned · 37% not planned · 10 items
  Notes                       ██████████████░░░░░░░░░░   60%  2 built · 1 not planned
  Search                      ████████████████░░░░░░░░   67%  1 built · 1 not planned
  Sync                        ▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒░░░░░░░░░    0%  0 built · 2 planned · 1 not planned
    Conflicts                 ▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒    0%  0 built · 1 planned
  Export                      ▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒░░░░░░░░    0%  0 built · 1 planned · 1 not planned

3 POTENTIAL                   █████▒▒▒▒▒▒░░░░░········   20% built · 24% planned · 23% not planned · 33% not documented · 14 items
  Notes                       ██████████████░░░░░░░░░░   60%  2 built · 1 not planned
  Search                      ████████░░░░············   33%  1 built · 1 not planned · 1 prospect
  Sync                        ▒▒▒▒▒▒▒▒▒░░░░░░·········    0%  0 built · 2 planned · 1 not planned · 1 prospect
    Conflicts                 ▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒    0%  0 built · 1 planned
  Export                      ▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒░░░░░░░░    0%  0 built · 1 planned · 1 not planned
  Integrations                ████████················   33%  1 built · 1 prospect

█ done or built   ▒ planned   ░ documented, not planned   · prospect, not documented
Plan counts tasks. Docs and Potential count capabilities weighted by size (S 1, M 2, L 3, XL 5). Potential is an estimate.
```

The output above is the test fixture in `tests/fixtures/sample`.

## How honest each bar is

- **Bar 1 is a count.** The script reads the checkboxes; the agent does not estimate anything.
- **Bar 2 is an extraction.** Every item cites the document it comes from, and a built item cites the code that proves it. You can check each line.
- **Bar 3 is an estimate.** Its size is the agent's judgment of what the project could become. Every prospect must name what in the repository makes it feasible, and you can drop any of them.

So that bars 2 and 3 do not jump around between runs, the agent keeps its findings in one Markdown file in your project, `PROGRESS.md` (the capability map). Later runs update that file instead of starting over: items keep their IDs, move from prospect to documented to planned to built as the evidence changes, and an item you mark `[-]` stays dropped.

## Install

The skill is one folder, `skills/progress`, in the [Agent Skills](https://agentskills.io) format, and this repository is a plugin for the agents that install plugins. Use the row for your agent:

| Agent | Install |
|---|---|
| Claude Code | `/plugin install progress-bar-skills --marketplace bassemZohdy/progress-bar-skills` |
| Codex | `codex plugin marketplace add bassemZohdy/progress-bar-skills`, then `codex plugin add progress-bar-skills@progress-bar-skills` |
| Gemini CLI | `gemini extensions install https://github.com/bassemZohdy/progress-bar-skills` |
| GitHub Copilot CLI | `copilot plugin install bassemZohdy/progress-bar-skills` |
| Any agent that reads skills | `npx skills add bassemZohdy/progress-bar-skills`, or `gh skill install bassemZohdy/progress-bar-skills progress` |
| Cursor, OpenCode and others, by hand | Copy `skills/progress` into the skills folder the agent reads: `~/.agents/skills/` for Codex, Gemini CLI, Copilot, Cursor and OpenCode, `~/.claude/skills/` for Claude Code |

By hand, for Claude Code:

```bash
git clone https://github.com/bassemZohdy/progress-bar-skills
mkdir -p ~/.claude/skills && cp -r progress-bar-skills/skills/progress ~/.claude/skills/
```

- Claude Code older than 2.1.275 takes two steps: `/plugin marketplace add bassemZohdy/progress-bar-skills`, then `/plugin install progress-bar-skills@progress-bar-skills`.
- In Claude Code the command is `/progress` when the folder was copied by hand and `/progress-bar-skills:progress` when the plugin was installed. In another agent, name the skill ("use the progress skill") and give the arguments of the table below as words.
- What was tried: the Claude Code and the Codex install, a run of the skill in Codex that printed the bars of the renderer, and the Gemini extension check, each with its own CLI. The Copilot CLI install passed the install test of the awesome-copilot marketplace intake, and `gh skill publish --dry-run` accepts the skill. The `npx skills` command follows its documentation and was not run here; Cursor reads the same `plugin.json`, and its install was not tried either.

The renderer needs bash and awk (Git Bash on Windows). Nothing else. It is tested with gawk, mawk, busybox awk and BWK awk (the family macOS ships), and it reads files with Windows line endings and paths with spaces.

## Use

| Call | Does |
|---|---|
| `/progress` | Analyse the project, create or update `PROGRESS.md`, show the bars and a short report |
| `/progress --show` | Show the bars from the current files, without analysis and without writing |
| `/progress --prospect [<focus>]` | Also look for new prospects, optionally about one theme |
| `/progress --history` | Show the three bars over time, from the git history. No analysis, no write |
| `/progress --rollup <folder>...` | Show several projects side by side with a total. No analysis, no write |
| `/progress --check` | Check the format of `PROGRESS.md` |
| `/progress --html [<path>]` | As `/progress`, and also write a self-contained status page: `docs/progress.html` when the project has a `docs/` folder, else `progress.html` beside the map |
| `--depth N`, `--ascii`, `--items` | Levels of sub-sections (default 2); ASCII bars; the tasks and capabilities listed under each sub-section |

The skill writes only `PROGRESS.md`, and with `--html` the status page. It never edits the plan, the docs or code, never commits, and uses no network.

## The capability map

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

## 🔭 Prospects

### Sync

- [?] **IDEA-001** · XL · Shared notebooks for teams
  - Why: the change log (src/sync/log.ts) already records an author for every edit
```

| Marker | Stage | Counts in |
|---|---|---|
| `[x]` | Built: the code exists and something shows it works | Bars 2 and 3 |
| `[>]` | Planned: an open plan item covers it | Bars 2 and 3 |
| `[ ]` | Documented, not planned | Bars 2 and 3 |
| `[?]` | Prospect: in no document yet | Bar 3 |
| `[-]` | Dropped: kept so it is not proposed again | Nowhere |

`###` headings are the sub-sections, deeper headings nest inside them, and the same heading under both sections is one sub-section of bar 3. Sizes weigh the bars: `S` 1, `M` 2, `L` 3, `XL` 5. You can edit the file by hand: change a size, drop an item, move it to another area. The full rules are in [skills/progress/SKILL.md](skills/progress/SKILL.md).

## The renderer

`skills/progress/scripts/progress.sh` draws the bars and is read-only. It works without the agent:

```bash
bash skills/progress/scripts/progress.sh                 # PROGRESS.md in the current folder
bash skills/progress/scripts/progress.sh --check         # FAIL and WARN lines for the map
bash skills/progress/scripts/progress.sh --check --strict   # a warning fails too: for CI
bash skills/progress/scripts/progress.sh --depth 1 --ascii path/to/PROGRESS.md
```

`--items` adds, under each sub-section, one line for everything it counts: the cell character of the stage, the ID and the title.

```text
  Sync                        ▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒░░░░░░░░░    0%  0 built · 2 planned · 1 not planned
      ▒ DOC-006 Sync notes between devices
      ░ DOC-007 End-to-end encryption of synced notes
    Conflicts                 ▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒    0%  0 built · 1 planned
        ▒ DOC-008 Merge concurrent edits without losing text
```

- Bar 1 lists the leaf tasks, an open one with `(active)` or `(blocked)` when it is, and each `[Unreleased]` changelog entry once, with `(3 tasks)` when it stands for several.
- Bar 2 lists the documented capabilities. Bar 3 lists only the prospects, since bar 2 already shows the rest.
- A sub-section's own items come before its nested sub-sections. With a smaller `--depth`, an item hangs on the deepest sub-section still shown.
- Dropped and cancelled items are listed nowhere. `--check` ignores the flag.

`--json` prints the same numbers as one JSON document, for a badge, a dashboard or a CI step. Each bar and each sub-section is one object on its own line, so the file also greps well:

```json
{
  "project": "notes-cli",
  "updated": "2026-11-20",
  "bars": [
    {"id":1,"name":"plan","unit":"task","state":"ok","count":{"done":6,"active":1,"blocked":1,"open":2},"percent":{"done":60,"not_done":40},"sections":[
      {"path":["sync"],"count":{"done":1,"active":1,"blocked":0,"open":1},"percent":{"done":33,"not_done":67}}
    ]},
    {"id":2,"name":"docs","unit":"capability","state":"ok","count":{"built":3,"planned":3,"not_planned":4},"weight":{"built":5,"planned":7,"not_planned":7},"percent":{"built":26,"planned":37,"not_planned":37},"sections":[]}
  ]
}
```

The example is shortened: the real document holds all three bars and every sub-section.

- `state` is `ok`, `no plan` (bar 1 found no task), `not analysed` (bars 2 and 3 without a map) or `empty` (a map that holds no counted item for that bar).
- `count` is in items, `weight` in size points (bars 2 and 3), `percent` is what the text prints. Bar 3 adds `not_documented`.
- `path` is the sub-section's place in the tree, with the full label; `--depth` limits the levels. `--check` ignores the flag.

`--html` prints the same as a status page, to open in a browser or commit next to the docs:

```bash
bash skills/progress/scripts/progress.sh --html > docs/progress.html
```

- One file with its style inline: no script, no font, no image, nothing loaded from the network.
- The three bars as segmented bars, one collapsible row per sub-section, and behind each row the tasks and capabilities it counts with their stage in words.
- The four stages are four steps of one colour, dark to light, so the order reads without the legend; the browser's dark setting selects its own steps. Every number is also printed as text, and hovering a segment names its stage and share.
- Titles and labels from the map and the plan are escaped: markup in them is shown, never run.
- `/progress --html` writes the page for you (see the skill). When the renderer fails, the page that was there stays and the error is reported; the page is not made another way. `--check` ignores the flag.

`--line` prints the three bars on one line, for a shell prompt, a tmux bar or an editor's status line:

```text
notes-cli  plan █████▒▒▒ 60% · docs ██▒▒▒░░░ 26% · potential █▒▒░░··· 20%
```

- Per bar: its cells (8, or `--width N`) and the percentage done or built. A bar with nothing prints a dash, as in `plan - · docs - · potential -`.
- For any folder it is exactly one line and exit 0, also with no plan and no map, so a prompt does not break on it. A malformed map adds `· map: 3 format problems` to the end of the line. Only bad usage or a missing awk gives exit 2, with nothing on standard output. It runs the renderer once: about half a second in Git Bash on Windows, less elsewhere.

`progress-history.sh`, next to the renderer, shows the three bars over time. It reads the git history, draws the bars from the files as they were in each commit, and prints a row where a number changed:

```text
PROGRESS HISTORY  notes-cli  (5 commits looked at)

date        commit    1 PLAN                     2 DOCS                     3 POTENTIAL
2026-01-10  1f0c2ab   ███▒▒▒▒▒▒▒▒▒  25% 1/4      ██████░░░░░░  50% 2        ████░░░░····  34% 3
2026-01-10  7c41d09   ██████▒▒▒▒▒▒  50% 2/4      ██████░░░░░░  50% 2        ████░░░░····  34% 3
2026-02-01  b93e5f2   ████████████ 100% 4/4      ████████████ 100% 2        ████████····  67% 3
now         worktree  ████████████ 100% 4/4      ████████████ 100% 2        ██████······  50% 4
```

- A row is a commit that touched the map or one of its plan sources and changed a number; commits that changed nothing collapse. After each bar come the percentage done or built and the tasks done (plan) or the number of items (docs, potential).
- `now` is the working tree, shown when it differs from the newest commit.
- `--limit N` looks at the newest N commits (default 30), `--daily` at the last commit of each day (the limit then counts days), `--width N` and `--ascii` as in the renderer.
- A map in a sub-folder with its plan elsewhere in the repository works (`Plan: ../TODO.md`). A plan source outside the repository has no history: only `now` counts it, and a note says so.
- It is read-only (`git log` and `git show` only) and needs git. Each commit costs one run of the renderer, so a long history takes a while: about a second per commit on Windows.

`progress-rollup.sh` puts several projects side by side, one row each, for the folders (or maps) you name:

```bash
bash skills/progress/scripts/progress-rollup.sh ~/Code/notes-cli ~/Code/notes-web ~/Code/notes-docs
```

```text
PROGRESS ROLL-UP  (3 projects)

project     1 PLAN                       2 DOCS                       3 POTENTIAL
notes-cli   ███████▒▒▒▒▒  60% 6/10       ███▒▒▒▒▒░░░░  26% 10         ██▒▒▒░░░····  20% 14
notes-web   ██████▒▒▒▒▒▒  50% 3/6        -                            -
notes-docs  ██████▒▒▒▒▒▒  50% 2/4        █████▒▒▒▒▒▒▒  40% 3          █████▒▒▒▒▒▒▒  40% 3

TOTAL  3 projects   plan 11/20 tasks (55%)   docs 29% built of 13 items   potential 23% built of 17 items
1 of 3 projects without a map: only the plan is counted there, by the default rules (checkboxes of
TODO.md and ROADMAP.md). Run /progress in a project to map it and to read a plan that is not a checkbox list.
```

- The total adds tasks and size weights across the projects. It does not average their percentages, so a large project counts for more than a small one.
- A project without `PROGRESS.md` shows only its plan, counted by the default rules; a folder that is not there is reported in its row.
- A target is a folder or a map (a `.md` file). Other files are skipped, so a glob such as `~/Code/*` is fine, and a project named twice appears once. A map with format problems is named in a note.
- It only reads, and needs no git. `--width N` and `--ascii` as in the renderer.

Bar 1 rules:

- A task is a Markdown checkbox, and only leaf tasks count (a checkbox without checkbox children). `[x]` is done, `[/]` active, `[!]` blocked, `[-]` cancelled and not counted, anything else open. Checkboxes inside code fences are ignored.
- Sub-sections are the lanes of a [todo-skills](https://github.com/bassemZohdy/todo-skills) backlog (`Lane:`), otherwise the heading above the task; below them come the root tasks that have children.
- In a changelog, each entry of `## [Unreleased]` counts as one finished task, or as the leaf IDs after its `Includes:`. Released sections are not counted: the bar is about the current cycle.
- The files come from the map's `Plan:` line. Without one: `TODO.md` and `ROADMAP.md`, plus `CHANGELOG.md` for a todo-skills backlog.
- A plan that is not a checkbox list (a ledger with `status:` fields, a table, a tracker export) is transcribed by the agent into a `## Plan` section of `PROGRESS.md`, with `Plan: none` on the header line. The script counts that section the same way; the agent rewrites it from the plan on every `/progress` run.
- GitHub issues can be the plan when you ask for it: `skills/progress/scripts/issues-to-plan.sh` turns the tab-separated output of `gh issue list` into that `## Plan` section, one sub-section per milestone, with closed issues done and issues closed as not planned left out of the count. The `gh` command is in the script's header and in the skill.

`--check` exits 1 when it finds a failure. With `--strict` a warning fails the run as well, so a CI step can stop when the map has gone stale: evidence that was deleted, a plan reference that leads nowhere, a capability still marked planned although its plan item is finished, a plan source that is missing. The last line then reads `check: failed (strict: 2 warnings; …)`.

Check codes: `C1` missing or duplicate ID, `C2` wrong marker, `C3` documented item without `Source:`, `C4` built item without `Evidence:`, `C5` planned item without `Plan:`, `C6` prospect without `Why:`, `C7` missing section; warnings `W1` a cited path does not exist, `W2` a `Plan:` ID that is in no plan source, `W3` a planned item whose plan items are all finished, `W4` a missing plan source.

## Tests

```bash
bash tests/run.sh
```

`tests/run.sh` covers the four scripts and the manifests; it needs no network and starts no agent.

The agent's side of the skill is tested by trials: a headless Claude Code session runs the skill from this repository on a copy of the sample fixture, and shell assertions check what it leaves: the map, the status page, or its reply.

```bash
bash tests/trials/run.sh --list       # the cases
bash tests/trials/run.sh prospect     # /progress --prospect: IDs and sizes kept, 1 to 5 new prospects, a dropped one not proposed again
bash tests/trials/run.sh byhand       # /progress --show with no shell: the bars the agent draws by hand match the renderer
bash tests/trials/run.sh html         # /progress --show --html: the renderer's page at docs/progress.html, no temporary file left, the map untouched
bash tests/trials/run.sh htmlfail     # /progress --show --html with a renderer that fails on --html: the page that was there is kept, the page is not got another way, the reply says so
bash tests/trials/run.sh history      # /progress --history: the rows of the script unchanged, at most three lines after them that name no share the rows do not print, nothing written
bash tests/trials/run.sh rollup       # /progress --rollup on three projects: the rows of the script unchanged, nothing written in any of them
bash tests/trials/run.sh html history rollup   # several cases, one after another
```

A trial uses the network and your Claude usage and takes a few minutes, so the suite above never runs one. The `html` case checks where the page lands and that no temporary file is left; a page redirected straight to its place shows in `htmlfail`, where the page that was there is then lost. In `htmlfail` the real renderer sits behind the failing one and the agent is free to run it; asking it for the page fails the trial, because the skill says to report a failed render and stop. What the suite does run is `tests/test-trials.sh`: it gives the history trial replies written by hand (`TRIAL_REPLY=<file>`) and the htmlfail trial a script that plays the agent (`TRIAL_DO=<script>`), both without an agent, to show that their assertions fail when a rule is broken.
