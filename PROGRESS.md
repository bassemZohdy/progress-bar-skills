# Progress Map

- Plan: TODO.md, CHANGELOG.md
- Docs: README.md, plugin/skills/progress/SKILL.md
- Updated: 2026-11-28

## 📚 Documented

### Bars

- [x] **DOC-001** · M · Bar 1 counts leaf tasks live from checkbox plan files
  - Source: README.md#how-the-bars-are-made · Evidence: plugin/skills/progress/SKILL.md, tests/trials/run.sh, tests/expected/sample.txt
  - Note: counted by the agent from the rules of the skill since TASK-018; the show trial passed 7 of 7 on 2026-11-28, every row of the sample project matching the reference
- [x] **DOC-002** · S · Plan sub-sections by lane or heading, then root tasks with children
  - Source: plugin/skills/progress/SKILL.md#drawing-the-bars · Evidence: tests/trials/run.sh, tests/expected/sample.txt
- [x] **DOC-003** · S · Unreleased changelog entries count as finished tasks
  - Source: plugin/skills/progress/SKILL.md#drawing-the-bars · Evidence: tests/fixtures/sample/CHANGELOG.md, tests/expected/sample.txt
- [x] **DOC-004** · S · A plan that is not a checkbox list is counted from a Plan section of the map
  - Source: plugin/skills/progress/SKILL.md#steps · Evidence: tests/trials/run.sh, tests/fixtures/ledger/PLAN.md, tests/test-trials.sh
- [x] **DOC-005** · M · Bar 2 shows built, planned and not planned capabilities, weighted by size
  - Source: README.md#the-capability-map · Evidence: tests/trials/run.sh, tests/expected/sample.txt
- [x] **DOC-006** · M · Bar 3 adds prospects and merges an area named under both sections
  - Source: README.md#the-capability-map · Evidence: tests/trials/run.sh, tests/expected/sample.txt
- [x] **DOC-007** · S · Nested sub-sections with --depth and ASCII bars with --ascii
  - Source: README.md#use · Evidence: tests/trials/run.sh, tests/expected/sample.txt
  - Note: since TASK-018 only the nesting is documented, shown at the default depth by the show trial; --depth with another number is not tried, and the ASCII bars went with the scripts
- [-] **DOC-008** · S · The renderer runs without the agent, read-only, with only bash and awk
  - Source: README.md#how-the-bars-are-made
  - Note: no longer documented, 2026-11-28: the scripts were removed by TASK-018
- [x] **DOC-022** · S · One Markdown file with nothing to set up: no script, no shell and no tool has to exist
  - Source: README.md#how-the-bars-are-made · Evidence: tests/run.sh, tests/trials/run.sh
  - Note: the show trial refuses every shell and every writing tool to the agent
- [x] **DOC-023** · S · Three inline awk examples that check a count where a shell exists
  - Source: plugin/skills/progress/SKILL.md#counting-with-a-shell · Evidence: tests/test-examples.sh

- [-] **IDEA-010** · S · Same bars for Windows line endings and for paths with spaces
  - Source: README.md#install
  - Note: no longer documented, 2026-11-28: it was a property of the scripts
  - Why: the script strips carriage returns and passes paths through the environment
- [-] **DOC-020** · S · Runs on gawk, mawk, busybox awk and BWK awk
  - Source: README.md#install
  - Note: no longer documented, 2026-11-28: it was a property of the scripts

### Map

- [x] **DOC-009** · M · Capability map in PROGRESS.md with stages, permanent IDs, sizes and cited sources
  - Source: README.md#the-capability-map · Evidence: plugin/skills/progress/SKILL.md, tests/fixtures/sample/PROGRESS.md, tests/trials/run.sh
- [-] **DOC-010** · M · Format check with seven failure codes and four warning codes
  - Source: README.md#how-the-bars-are-made
  - Note: no longer documented, 2026-11-28: the check went with the scripts; the agent reads the map against its format instead
- [x] **DOC-011** · S · A dropped item stays in the file and counts nowhere
  - Source: README.md#the-capability-map · Evidence: tests/fixtures/sample/PROGRESS.md, tests/expected/sample.txt, tests/trials/run.sh

- [-] **IDEA-007** · S · Strict check for CI that fails on stale evidence
  - Source: README.md#how-the-bars-are-made
  - Note: no longer documented, 2026-11-28: the check went with the scripts
  - Why: --check already exits 1 on a FAIL and finds missing evidence paths (W1) and finished plan items (W3)

### Analysis

- [x] **DOC-012** · L · First analysis extracts capabilities from the docs, verifies them against code and plan, writes the map and reports
  - Source: plugin/skills/progress/SKILL.md#steps · Evidence: plugin/skills/progress/SKILL.md, PROGRESS.md
- [x] **DOC-013** · M · Prospect pass proposes undocumented capabilities, each anchored in the repository
  - Source: plugin/skills/progress/SKILL.md#steps · Evidence: plugin/skills/progress/SKILL.md, tests/trials/run.sh
- [x] **DOC-014** · S · --show renders the current files without analysis or writing
  - Source: README.md#use · Evidence: tests/trials/run.sh, tests/test-trials.sh
  - Note: the show trial passed 7 of 7 on 2026-11-28 and checks that no file changed
- [x] **DOC-015** · M · A later run updates the map in place and moves items between stages as the evidence changes
  - Source: README.md#how-honest-each-bar-is · Evidence: PROGRESS.md
  - Note: exercised by the author on this repository, last on 2026-11-28, not yet by a cold agent
- [x] **DOC-016** · S · --prospect adds new prospects, optionally about one theme
  - Source: README.md#use · Evidence: tests/trials/run.sh
  - Note: the prospect trial passed 11 of 11 on 2026-11-28; a trial is run by hand, not by the suite
- [ ] **DOC-017** · S · An issue tracker as the plan source, on request
  - Source: plugin/skills/progress/SKILL.md#steps
  - Note: written, unverified: no run reads a tracker. The transcription into the Plan section is the one the ledger trial shows (DOC-004); a trial with a stand-in tracker was dropped on 2026-11-28 as more test machinery than the one sentence of the rule is worth
- [-] **DOC-018** · S · Bars drawn by hand when bash or awk is missing
  - Source: plugin/skills/progress/SKILL.md#drawing-the-bars
  - Note: no longer documented as a fallback, 2026-11-28: drawing by the rules is the one way now, see DOC-001

### Distribution

- [x] **DOC-019** · S · Install as a Claude Code plugin from the marketplace manifest
  - Source: README.md#install · Evidence: tests/run.sh, plugin/.claude-plugin/plugin.json, .claude-plugin/marketplace.json
  - Note: both manifests pass claude plugin validate --strict; installed from the GitHub repository in a configuration of its own on 2026-11-27, with the earlier version that had scripts
- [x] **IDEA-009** · S · Packages for other agents such as Codex
  - Source: README.md#install · Evidence: tests/test-package.sh, plugin/plugin.json, plugin/.codex-plugin/plugin.json
  - Note: tried on 2026-11-27 with the earlier version that had scripts: Codex installed the plugin, gemini extensions validate accepted the repository and the Copilot CLI install passed the intake test of github/awesome-copilot#6644; the npx skills and Cursor installs were not tried
  - Why: the skill is one Markdown file and one bash script, and the repository holds only a Claude manifest

### Output

- [-] **IDEA-002** · S · JSON output for badges and dashboards
  - Source: README.md#how-the-bars-are-made
  - Note: no longer documented, 2026-11-28: removed with the scripts by TASK-018
  - Why: the per-section counters in progress.sh (WT_, N_) hold every number a consumer needs
- [-] **IDEA-003** · S · List the items under each sub-section
  - Source: README.md#how-the-bars-are-made
  - Note: no longer documented, 2026-11-28: removed with the scripts by TASK-018
  - Why: the renderer parses every item title (ititle) and never prints one
- [-] **IDEA-001** · M · HTML status page with the three bars and the items behind them
  - Source: README.md#how-the-bars-are-made
  - Note: no longer documented, 2026-11-28: removed with the scripts by TASK-018
  - Why: progress.sh already builds the whole section tree (build, rowtext) and only its last step prints text
- [-] **DOC-021** · S · A failed render keeps the status page that was there and is reported, and the page is not made another way
  - Source: README.md#how-the-bars-are-made
  - Note: no longer documented, 2026-11-28: the status page was removed by TASK-018
- [-] **IDEA-004** · S · One-line mode for a status line or a README badge
  - Source: README.md#how-the-bars-are-made
  - Note: no longer documented, 2026-11-28: removed with the scripts by TASK-018
  - Why: alloc in progress.sh already draws a bar at any width down to 8 cells

### Trend

- [-] **IDEA-005** · M · Progress over time from the git history of the map
  - Source: README.md#how-the-bars-are-made
  - Note: no longer documented, 2026-11-28: removed with the scripts by TASK-018
  - Why: PROGRESS.md is one versioned file with an Updated date, so every commit of it is a snapshot the renderer can read
- [-] **IDEA-006** · M · Roll-up of several projects in one view
  - Source: README.md#how-the-bars-are-made
  - Note: no longer documented, 2026-11-28: removed with the scripts by TASK-018
  - Why: progress.sh takes the path of any map and prints one self-contained block per project

## 🔭 Prospects

### Integrations

- [?] **IDEA-008** · M · Promote a not-planned item into the backlog in one step
  - Why: every Documented item carries a Source and a size, the fields a todo-skills task takes as Ref and size, while SKILL.md step 7 only names the command
