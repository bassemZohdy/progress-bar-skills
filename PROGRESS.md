# Progress Map

- Plan: TODO.md, CHANGELOG.md
- Docs: README.md, skills/progress/SKILL.md
- Updated: 2026-11-27

## 📚 Documented

### Bars

- [x] **DOC-001** · M · Bar 1 counts leaf tasks live from checkbox plan files
  - Source: README.md#the-renderer · Evidence: skills/progress/scripts/progress.sh, tests/expected/sample.txt
- [x] **DOC-002** · S · Plan sub-sections by lane or heading, then root tasks with children
  - Source: README.md#the-renderer · Evidence: tests/expected/sample.txt, tests/expected/roadmap-no-map.txt
- [x] **DOC-003** · S · Unreleased changelog entries count as finished tasks
  - Source: README.md#the-renderer · Evidence: tests/fixtures/sample/CHANGELOG.md, tests/expected/sample.txt
- [x] **DOC-004** · S · A plan that is not a checkbox list is counted from a Plan section of the map
  - Source: README.md#the-renderer · Evidence: tests/fixtures/snapshot/PROGRESS.md, tests/expected/snapshot.txt
- [x] **DOC-005** · M · Bar 2 shows built, planned and not planned capabilities, weighted by size
  - Source: README.md#the-capability-map · Evidence: skills/progress/scripts/progress.sh, tests/expected/sample.txt
- [x] **DOC-006** · M · Bar 3 adds prospects and merges an area named under both sections
  - Source: README.md#the-capability-map · Evidence: skills/progress/scripts/progress.sh, tests/expected/sample.txt
- [x] **DOC-007** · S · Nested sub-sections with --depth and ASCII bars with --ascii
  - Source: README.md#use · Evidence: tests/expected/sample-ascii-depth1.txt, tests/expected/sample-depth0-wide.txt
- [x] **DOC-008** · S · The renderer runs without the agent, read-only, with only bash and awk
  - Source: README.md#the-renderer · Evidence: tests/run.sh

- [x] **IDEA-010** · S · Same bars for Windows line endings and for paths with spaces
  - Source: README.md#install · Evidence: tests/run.sh
  - Why: the script strips carriage returns and passes paths through the environment
- [x] **DOC-020** · S · Runs on gawk, mawk, busybox awk and BWK awk
  - Source: README.md#install · Evidence: tests/run.sh, skills/progress/scripts/progress.sh
  - Note: the suite was run by hand under each awk in containers, not in CI

### Map

- [x] **DOC-009** · M · Capability map in PROGRESS.md with stages, permanent IDs, sizes and cited sources
  - Source: README.md#the-capability-map · Evidence: skills/progress/scripts/progress.sh, tests/fixtures/sample/PROGRESS.md
- [x] **DOC-010** · M · Format check with seven failure codes and four warning codes
  - Source: README.md#the-renderer · Evidence: tests/expected/bad-check.txt, tests/fixtures/bad/PROGRESS.md
- [x] **DOC-011** · S · A dropped item stays in the file and counts nowhere
  - Source: README.md#the-capability-map · Evidence: tests/fixtures/sample/PROGRESS.md, tests/expected/sample.txt

- [x] **IDEA-007** · S · Strict check for CI that fails on stale evidence
  - Source: README.md#the-renderer · Evidence: tests/test-strict.sh, skills/progress/scripts/progress.sh
  - Why: --check already exits 1 on a FAIL and finds missing evidence paths (W1) and finished plan items (W3)

### Analysis

- [x] **DOC-012** · L · First analysis extracts capabilities from the docs, verifies them against code and plan, writes the map and reports
  - Source: skills/progress/SKILL.md#steps · Evidence: skills/progress/SKILL.md, PROGRESS.md
- [x] **DOC-013** · M · Prospect pass proposes undocumented capabilities, each anchored in the repository
  - Source: skills/progress/SKILL.md#steps · Evidence: skills/progress/SKILL.md, PROGRESS.md
- [x] **DOC-014** · S · --show renders the current files without analysis or writing
  - Source: README.md#use · Evidence: skills/progress/SKILL.md, skills/progress/scripts/progress.sh
- [x] **DOC-015** · M · A later run updates the map in place and moves items between stages as the evidence changes
  - Source: README.md#how-honest-each-bar-is · Evidence: PROGRESS.md
  - Note: exercised once, by the author on this repository on 2026-11-27, not yet by a cold agent
- [x] **DOC-016** · S · --prospect adds new prospects, optionally about one theme
  - Source: README.md#use · Evidence: tests/trials/run.sh
  - Note: the prospect trial passed 11 of 11 on 2026-11-27; a trial is run by hand, not by the suite
- [x] **DOC-017** · S · An issue tracker as the plan source, on request
  - Source: skills/progress/SKILL.md#steps · Evidence: skills/progress/scripts/issues-to-plan.sh, tests/test-issues.sh
  - Note: proven on a fixture issue list, not yet against a live tracker
- [x] **DOC-018** · S · Bars drawn by hand when bash or awk is missing
  - Source: skills/progress/SKILL.md#bars-without-the-script · Evidence: tests/trials/run.sh
  - Note: the byhand trial passed 6 of 6 on 2026-11-27; a trial is run by hand, not by the suite

### Distribution

- [x] **DOC-019** · S · Install as a Claude Code plugin from the marketplace manifest
  - Source: README.md#install · Evidence: tests/run.sh, .claude-plugin/plugin.json, .claude-plugin/marketplace.json
  - Note: both manifests pass claude plugin validate --strict; installed from the GitHub repository in a configuration of its own on 2026-11-27
- [x] **IDEA-009** · S · Packages for other agents such as Codex
  - Source: README.md#install · Evidence: tests/test-package.sh, plugin.json, gemini-extension.json
  - Note: on 2026-11-27 Codex installed the plugin and, run headless on the sample project, printed the bars of the renderer; gemini extensions validate accepts the repository; the Copilot CLI install passed the install test of the awesome-copilot intake (github/awesome-copilot#6644) and gh skill publish --dry-run accepts the skill; the npx skills and Cursor installs were not tried
  - Why: the skill is one Markdown file and one bash script, and the repository holds only a Claude manifest

### Output

- [x] **IDEA-002** · S · JSON output for badges and dashboards
  - Source: README.md#the-renderer · Evidence: tests/test-json.sh, tests/expected/sample-json.txt
  - Why: the per-section counters in progress.sh (WT_, N_) hold every number a consumer needs
- [x] **IDEA-003** · S · List the items under each sub-section
  - Source: README.md#the-renderer · Evidence: tests/test-items.sh, tests/expected/sample-items.txt
  - Why: the renderer parses every item title (ititle) and never prints one
- [x] **IDEA-001** · M · HTML status page with the three bars and the items behind them
  - Source: README.md#the-renderer · Evidence: tests/test-html.sh, skills/progress/scripts/progress.sh, tests/trials/run.sh, tests/test-trials.sh
  - Note: as the agent command /progress --show --html, the html trial passed 9 of 9 on 2026-11-27
  - Why: progress.sh already builds the whole section tree (build, rowtext) and only its last step prints text
- [x] **DOC-021** · S · A failed render keeps the status page that was there and is reported, and the page is not made another way
  - Source: README.md#the-renderer · Evidence: tests/trials/run.sh, tests/test-trials.sh
  - Note: the htmlfail trial passed 11 of 11 on 2026-11-27 with the real renderer free to call (FIX-014); before that rule one run in five tried it
- [x] **IDEA-004** · S · One-line mode for a status line or a README badge
  - Source: README.md#the-renderer · Evidence: tests/test-line.sh, skills/progress/scripts/progress.sh
  - Why: alloc in progress.sh already draws a bar at any width down to 8 cells

### Trend

- [x] **IDEA-005** · M · Progress over time from the git history of the map
  - Source: README.md#the-renderer · Evidence: tests/test-history.sh, skills/progress/scripts/progress-history.sh, tests/trials/run.sh, tests/test-trials.sh
  - Note: as the agent command /progress --history, the history trial passed 7 of 7 on 2026-11-27, after FIX-012 stopped its comment from reading shares off the cells
  - Why: PROGRESS.md is one versioned file with an Updated date, so every commit of it is a snapshot the renderer can read
- [x] **IDEA-006** · M · Roll-up of several projects in one view
  - Source: README.md#the-renderer · Evidence: tests/test-rollup.sh, skills/progress/scripts/progress-rollup.sh, tests/trials/run.sh
  - Note: as the agent command /progress --rollup, the rollup trial passed 6 of 6 on 2026-11-27
  - Why: progress.sh takes the path of any map and prints one self-contained block per project

## 🔭 Prospects

### Integrations

- [?] **IDEA-008** · M · Promote a not-planned item into the backlog in one step
  - Why: every Documented item carries a Source and a size, the fields a todo-skills task takes as Ref and size, while SKILL.md step 7 only names the command
