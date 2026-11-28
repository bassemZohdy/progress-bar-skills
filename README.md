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

The output above is that of the sample project in `tests/fixtures/sample`.

## How honest each bar is

- **Bar 1 is a count.** The agent counts the checkboxes by fixed rules written in the skill. It is a count and not an estimate, though an agent can miscount a long list; the skill has commands to check the count where a shell exists.
- **Bar 2 is an extraction.** Every item cites the document it comes from, and a built item cites the code that proves it. You can check each line.
- **Bar 3 is an estimate.** Its size is the agent's judgment of what the project could become. Every prospect must name what in the repository makes it feasible, and you can drop any of them.

So that bars 2 and 3 do not jump around between runs, the agent keeps its findings in one Markdown file in your project, `PROGRESS.md` (the capability map). Later runs update that file instead of starting over: items keep their IDs, move from prospect to documented to planned to built as the evidence changes, and an item you mark `[-]` stays dropped.

## Install

The plugin is the folder `plugin/` of this repository: the skill, `plugin/skills/progress`, in the [Agent Skills](https://agentskills.io) format, and a manifest for each kind of agent. Use the row for your agent:

| Agent | Install |
|---|---|
| Claude Code | `/plugin install progress-bar-skills --marketplace bassemZohdy/progress-bar-skills` |
| Codex | `codex plugin marketplace add bassemZohdy/progress-bar-skills`, then `codex plugin add progress-bar-skills@progress-bar-skills` |
| GitHub Copilot CLI | `copilot plugin marketplace add bassemZohdy/progress-bar-skills`, then `copilot plugin install progress-bar-skills@progress-bar-skills` |
| Any agent that reads skills | `npx skills add bassemZohdy/progress-bar-skills` |
| Gemini CLI, Cursor, OpenCode and others, by hand | Copy `plugin/skills/progress` into the skills folder the agent reads: `~/.agents/skills/` for Codex, Gemini CLI, Copilot, Cursor and OpenCode, `~/.claude/skills/` for Claude Code |

By hand, for Claude Code:

```bash
git clone https://github.com/bassemZohdy/progress-bar-skills
mkdir -p ~/.claude/skills && cp -r progress-bar-skills/plugin/skills/progress ~/.claude/skills/
```

- Claude Code older than 2.1.275 takes two steps: `/plugin marketplace add bassemZohdy/progress-bar-skills`, then `/plugin install progress-bar-skills@progress-bar-skills`.
- In Claude Code the command is `/progress` when the folder was copied by hand and `/progress-bar-skills:progress` when the plugin was installed. In another agent, name the skill ("use the progress skill") and give the arguments of the table below as words.
- What was tried, each with its own CLI: the Claude Code and the Codex install of this folder. The Copilot and the `npx skills` commands follow their documentation and were not run here; with an earlier layout of this repository the Copilot CLI install passed the install test of the awesome-copilot marketplace intake.

The skill is one Markdown file and ships no script, so there is nothing to set up: no shell, no interpreter and no tool has to exist on the machine. The folder `plugin/` holds Markdown, JSON and an icon only; the tests are outside it.

## Use

| Call | Does |
|---|---|
| `/progress` | Analyse the project, create or update `PROGRESS.md`, show the bars and a short report |
| `/progress --show` | Show the bars from the current files, without analysis and without writing |
| `/progress --prospect [<focus>]` | Also look for new prospects, optionally about one theme |
| `--depth N` | Levels of sub-sections to show (default 2) |

The skill writes only `PROGRESS.md`. It never edits the plan, the docs or code, never commits, and uses no network unless you ask it to read an issue tracker as the plan.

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

`###` headings are the sub-sections, deeper headings nest inside them, and the same heading under both sections is one sub-section of bar 3. Sizes weigh the bars: `S` 1, `M` 2, `L` 3, `XL` 5. You can edit the file by hand: change a size, drop an item, move it to another area. The full rules are in [plugin/skills/progress/SKILL.md](plugin/skills/progress/SKILL.md).

## How the bars are made

The agent counts and draws them itself, from rules in the skill: which checkbox is a task, how sizes weigh, how 24 cells and 100 per cent are shared out, and how a row is laid out. The rules are fixed, so the same files should give the same rows. It is still an agent that counts: on a long plan it can be off by a task, which a script would not be.

- No script comes with the skill. An earlier version drew the bars with bash and awk scripts and had a status page, the bars over time, a roll-up of several projects and a format check on top of them. They were removed to keep the skill one file that works in every agent with no setup; they are in the history of this repository.
- For a large plan or map, the skill holds three short `awk` examples that count the tasks and the weights when a shell is at hand. They are a check of the agent's count, not a part it depends on.
- `tests/expected/sample.txt` holds the rows of the sample project, as the earlier scripts printed them. A trial compares what an agent draws with it (see Tests).

## Tests

```bash
bash tests/run.sh
```

`tests/run.sh` covers the layout of the repository, the manifests, the three shell examples of the skill (`tests/test-examples.sh` takes them out of `SKILL.md` and runs them) and the checks of the trials; it needs no network and starts no agent.

What an agent does with the skill is tested by trials: a headless Claude Code session runs the skill from this repository on a copy of a sample project under `tests/fixtures`, and shell assertions check what it leaves, its reply or the map. `sample` is a project with a checkbox backlog and a map; `ledger` has no map, and its plan is a ledger of work packages with `status:` fields.

```bash
bash tests/trials/run.sh --list       # the cases
bash tests/trials/run.sh show         # /progress --show with no shell: every row has the cells, percentages and counts of tests/expected/sample.txt
bash tests/trials/run.sh prospect     # /progress --prospect: IDs and sizes kept, 1 to 5 new prospects, a dropped one not proposed again
bash tests/trials/run.sh ledger       # /progress on a plan that is no checkbox list: Plan: none, one task per work package with the marker of its status, the rows of bar 1
bash tests/trials/run.sh show prospect   # several cases, one after another
```

A trial uses the network and your Claude usage and takes a few minutes, so the suite above never runs one. What the suite does run is `tests/test-trials.sh`: it gives the `show` trial replies written by hand (`TRIAL_REPLY=<file>`), without an agent, to show that its comparison fails when a cell, a percentage or a count is wrong and passes when only a label or the order differs. It gives the `ledger` trial maps written by hand as well (`TRIAL_MAP=<file>`): the right map passes, and one with a checklist box taken as a task, a missing work package, a wrong marker or a task under the wrong heading fails on that point.
