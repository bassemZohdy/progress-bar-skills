# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- The plugin folder moved from `plugin/` to `plugins/progress-bar-skills/` (2026-12-15), and the Claude manifest gained the listing links and an icon for the Claude plugin directory. The skill text did not change. `SECURITY.md` added.

## [0.5.0-rc.1] - 2026-12-13

### Added

- **FEAT-064** Explain calculations and item sources on request.
- **FEAT-065** Select project scopes and combine compatible weights.
- **FEAT-066** Compare snapshots with a fresh reading using exact shares.
- **FEAT-067** Limit file reads, disclose omissions and offer plain text.
- **TASK-059** Check reference arithmetic, evidence fixtures and archived results offline.
- **TASK-060** Test the checkout and candidate archive in CI, including rejection controls.

### Fixed

- **FIX-048** Require explicit approval per destination and separate Vision consent. Updated PRIVACY.md and uninstall guidance.
- **FIX-049** Rebuild results before replacing any approved snapshot.
- **FIX-050** Use logical blocks for sizing and preserve historical fixtures.
- **FIX-052** Correct historical evidence summaries and separate discovery from accuracy.
- **FIX-053** Deduplicate scoped plan leaves and exclude fixtures.
- **FIX-054** Handle empty inputs and round cell and percentage totals independently.
- **FIX-055** Separate verified implementation, reported completion and unresolved evidence.
- **FIX-056** Include achieved goals in Vision estimates.
- **FIX-057** Store dated scoped counts and evidence with explicit legacy handling.
- **FIX-058** Validate all manifests structurally and check exact package contents.

### Documentation and distribution

- **TASK-062** Prepare a separate candidate version for the image-free distribution. No release or directory submission is implied.
- **TASK-063** Separate the quick start from trial history and directory evidence.
- The [paired trial](tests/trial-2026-12-13.md) covers one host. Native CLI comparisons are pending.

### Corrected

- **FIX-051** Withdraw the untraceable Plan percentage and correct the release containing TASK-041. At 29ef71e, Unreleased contained TASK-044, TASK-045 and TASK-046, each S. The published calculation included six additional released items.

### Changed

- **TASK-047** (fix): The plugin directory refuses images and fonts it cannot check, so plugin/ ships none: the icon of the Claude manifest and the icon of the Codex manifest are removed (with the assets folder), the Codex manifest loses composerIcon and logo, and the test now forbids image and font files under plugin/. Ref: README.md#install. Validated: `bash tests/run.sh`. Docs: updated README.md.
- **TASK-046** (docs): Bring the Roadmap state to the 2026-12-02 sweep: issue 6710 is open in the maintainer backlog with the contributor check at MEDIUM and no intake comment yet, so `/rerun-intake` was posted on it; the Copilot baseline was run and recorded the same day; skills.sh lists the skill with four installs; and bring the Plan line to ~69%. Ref: README.md#roadmap. Validated: `bash tests/run.sh`. Docs: updated README.md.

- **TASK-045** (test): Run the Copilot CLI comparison the rejection of issue 6644 asked for and record it as the addendum of `tests/trial-2026-12-01.md` (2026-12-02, Copilot CLI 1.0.118): the three baseline runs asking Copilot directly gave a bare item count with no Docs bar and no source line, while the three runs with the skill named gave the same bars-with-source-lines form with Plan ~75% in all three (the Docs figure split ~75%/~25% against ~67%/~33% on one size call); the plain question did not make Copilot load the skill, so the with-skill runs name it, as the README documents for other agents. Record the trial in the README and bring the Plan line to ~67%. Ref: tests/trial-2026-12-01.md, README.md#install. Validated: `bash tests/run.sh`. Docs: updated README.md.

- **TASK-044** (docs): Bring the Roadmap state to the filing of Copilot issue 6710 on 2026-12-01: the rejection of issue 6644 was addressed in v0.4.0 and the new submission is waiting for review; and bring the Plan line to ~64% with the seven done unreleased entries. Ref: README.md#roadmap. Validated: `bash tests/run.sh`. Docs: updated README.md.

## [0.4.0] - 2026-12-01

### Added

- **TASK-042** (test): Check in the repeatable trial: the sample project under `tests/sample` (three plan items, three documented capabilities), the protocol in `tests/trial.md` (fresh copy and fresh session per run, with-skill against without-skill, what counts as uplift), and the recorded runs of 2026-12-01 in `tests/trial-2026-12-01.md`: nine headless runs with read-only tools in Claude Code 2.1.332 and Codex 0.172.0; with the skill, six runs of six gave bars with source lines and Plan agreed at ~75% in five, the Docs figure split ~75%/~25% against ~67%/~33% on one size call; the three Claude runs without the skill gave a bare item count with no Docs bar and no source line; the Codex baseline was skipped (the skill could not be hidden without touching the global install). Ref: tests/trial.md, tests/trial-2026-12-01.md. Validated: `bash tests/run.sh`. Docs: updated README.md.

### Changed

- **TASK-043** (docs): Record the 0.4.0 trial in the README, tag the two new capabilities (anchor sizes, repeatable trial), bring the Plan line to ~60% with the six done unreleased entries, and bump the version to 0.4.0. Ref: README.md#install, README.md#features, plugin/plugin.json. Validated: `bash tests/run.sh`. Docs: updated README.md.
- **TASK-040** (docs): Bring the Roadmap state to 2026-12-01: Copilot rejected issue 6644 on 2026-11-30 (subjective weights, no evidence of repeatable uplift) and a new submission is needed once that is addressed; skills.sh checked as listing the skill; and record a trial in the Install section: in Pi, Claude Code and Codex, three fresh headless runs each with the skill agree on Plan ~75% and the same Docs sizes and states (one run miscounts the Docs total), while three runs each without it give an item count with no Docs bar. Ref: README.md#roadmap, README.md#install. Validated: `bash tests/run.sh`. Docs: updated README.md.
- **TASK-039** (docs): Say in the README that `npx skills add` was run (it installed the skill unchanged) and that skills.sh lists the skill, instead of saying the command was not run. Ref: README.md#install. Validated: `bash tests/run.sh`. Docs: updated README.md.
- **TASK-038** (docs): Tag the Roadmap line on the directory listings as planned instead of not planned, name the state of each directory in it, and make the Plan line show the one open item instead of "nothing open is planned". Ref: README.md#roadmap. Validated: `bash tests/run.sh`. Docs: updated README.md.

### Fixed

- **TASK-041** (fix): Anchor the sizes to what the item is in its file (a line is small, a paragraph or block of lines is medium, a heading, page or section of its own is large; when two anchors could apply, take the smaller), say a saved tag wins on every later run and is never re-sized, and have the vision bar show its items with their tags and let the user correct any before the bar is shown or saved. Answers the Copilot rejection of issue 6644 on subjective model-selected weights and vision judgments. Ref: plugin/skills/progress/SKILL.md. Validated: `bash tests/run.sh`. Docs: updated README.md.

Correction on 2026-12-13. The size anchors first shipped in 0.4.0. The earlier notes placed them in 0.3.1.

## [0.3.1] - 2026-11-29

### Changed

- **TASK-037** (docs): Tell in the README which agents the skill was run in, with the result on a sample project (Claude Code and Codex agree), and which could not be run (Gemini CLI, Copilot CLI). Ref: README.md#install. Validated: `bash tests/run.sh`. Docs: updated README.md.

### Fixed

- **FIX-036** (fix): Bar 2 gives one answer when the folder holds no code: the skill says so and marks a capability built only where a plan file or the changelog marks it done, else planned, so runs and agents agree. Ref: plugin/skills/progress/SKILL.md. Validated: `bash tests/run.sh`.

## [0.3.0] - 2026-11-29

### Added

- **FEAT-032** (feat): Close the roadmap gaps in the skill, still one Markdown file with no scripts: Bar 1 also reads issue exports, milestone files and ledgers; Bar 2 also reads a wiki folder and generated docs; with no features table the results are saved in a status doc or a README list; the bars take the form that fits where they are seen; a source line under each bar names the files and counts. Ref: README.md#roadmap. Validated: `bash tests/run.sh`. Docs: updated README.md. Includes: FEAT-032.1, FEAT-032.2, FEAT-032.3, FEAT-032.4, FEAT-032.5.

### Changed

- **TASK-035** (docs): Tell users of 0.1.0 in the README that the PROGRESS.md map it wrote is no longer read and can be deleted. Validated: `bash tests/run.sh`. Docs: updated README.md.
- **TASK-034** (docs): Give the README a Features list that tags the built capabilities with their size, so a plain /progress shows saved results with no new analysis; the Roadmap keeps only what is still open. Validated: `bash tests/run.sh`. Docs: updated README.md.

### Fixed

- **FIX-033** (fix): Bar 1 says "nothing open is planned" next to ~100% when every plan item is finished, so a finished backlog is not read as a finished project. Ref: plugin/skills/progress/SKILL.md. Validated: `bash tests/run.sh`.

## [0.2.0] - 2026-11-29

### Changed

- **TASK-025** (refactor): Rebuild the skill from a blank file: bars for Plan, Docs and an optional Vision, sizes 1/2/4, switches `--refresh` and `--vision`. The old version stays in git history.
- **TASK-026** (fix): A normal call shows saved results with no new analysis; the Plan result is saved as one line above the tags.
- **TASK-027** (fix): A normal call picks up a capability with no tag, or a missing Plan line, without a refresh.
- **TASK-028** (docs): A legend for the bar characters, and a Vision example that matches its numbers.
- **TASK-029** (fix): A changelog entry that matches a task already in the plan is not counted twice.
- **TASK-030** (docs): The README says that `--refresh` overwrites sizes corrected by hand, and that tags elsewhere are picked up after a refresh.
- **TASK-031** (fix): Declining to save writes nothing and still shows the bars; the Use row for `/progress` matches the skill.

### Added

- **TASK-024** (feat): Add the marketplace file Cursor reads at the root of a repository whose plugin sits in a folder, in the shape core-skills uses, so the Cursor marketplace finds the plugin in plugin/. Ref: README.md#install. Validated: `bash tests/test-package.sh`. Docs: none.

## [0.1.0] - 2026-11-28

### Added

- **FEAT-016** (feat): Package the skill for other agents and for the plugin directories: an Agent Plugins manifest (plugin.json) for Codex, Copilot and Cursor, a Gemini CLI extension manifest, frontmatter with only the fields of the Agent Skills specification, repository, homepage and an icon in the Claude manifest, and one install line per agent in the README. Ref: README.md#install. Validated: `bash tests/test-package.sh`. Docs: updated README.md.
- **FEAT-010** (feat): Add --line to the renderer: the three bars on one line, 8 cells each, for a shell prompt or a status line. Ref: README.md#the-renderer. Validated: `bash tests/test-line.sh`. Docs: updated README.md.
- **FEAT-009** (feat): Add progress-rollup.sh: one row per project with its three bars, for folders or maps given on the command line, and a total line; /progress --rollup shows it. Ref: README.md#the-renderer. Validated: `bash tests/test-rollup.sh`. Docs: updated README.md.
- **FEAT-008** (feat): Add progress-history.sh: the three bars over time, one row per commit of the map or its plan sources where a number changed, plus the working tree; /progress --history shows it. Ref: README.md#the-renderer. Validated: `bash tests/test-history.sh`. Docs: updated README.md.
- **FEAT-007** (feat): Add --html to the renderer: a self-contained status page with the three bars, a collapsible row per sub-section and the items behind it, in light and dark; /progress --html writes it to a file. Ref: README.md#the-renderer. Validated: `bash tests/test-html.sh`. Docs: updated README.md.
- **FEAT-006** (feat): Add --strict to the check: with it a warning fails the run like a failure, so CI can stop on stale evidence or a finished plan item. Ref: README.md#the-renderer. Validated: `bash tests/test-strict.sh`. Docs: updated README.md.
- **FEAT-005** (feat): Add --json to the renderer: the three bars with their sub-sections, counts, weights and percentages as one JSON document for badges and dashboards. Ref: README.md#the-renderer. Validated: `bash tests/test-json.sh`. Docs: updated README.md.
- **FEAT-004** (feat): Add --items to the renderer: under each sub-section list the tasks and capabilities it counts, each with the cell character of its stage, its ID and its title. Ref: README.md#the-renderer. Validated: `bash tests/test-items.sh`. Docs: updated README.md.
- **FEAT-001** (feat): Read a GitHub issue list into the Plan section of the map on request: scripts/issues-to-plan.sh turns the tab-separated output of gh issue list into checkbox tasks grouped by milestone, and SKILL.md step 2 names the gh command. Ref: plugin/skills/progress/SKILL.md. Validated: `bash tests/test-issues.sh`. Docs: updated README.md.

### Changed

- **TASK-022** (test): Show with a trial that a plan which is not a checkbox list is transcribed into the Plan section of the map: a ledger fixture with status fields, and a ledger case of the trial harness that runs /progress on it. Ref: plugin/skills/progress/SKILL.md#steps. Validated: `bash tests/test-trials.sh`. Docs: updated README.md.
- **TASK-020** (feat): Give the plugin what a plugin directory lists: a display name, a support link and a privacy policy, as in todo-skills. PRIVACY.md says what the plugin collects (nothing), reads and writes. Ref: README.md#install. From: TASK-019. Validated: `bash tests/test-package.sh`. Docs: added PRIVACY.md.
- **TASK-019** (refactor): Put the plugin in plugin/, as in the owner's other skill repositories: the manifests, the icon and the skill in that folder, the tests outside it, so that a plugin directory that accepts no code can take the folder. With it a Codex manifest and marketplace file as in todo-skills; the Gemini extension manifest goes, since an extension needs its skills at the root. Ref: README.md#install. From: TASK-015. Validated: `bash tests/test-package.sh`. Docs: updated README.md.
- **TASK-018** (refactor): Make the skill script-free, as its one edition: the agent counts and draws the bars from the rules of the skill, with short inline examples for counting where a shell exists. Removes the scripts and with them the status page, the bars over time, the roll-up, the JSON and one-line output, the item lists and the check, which are FEAT-001 and FEAT-004 to FEAT-010 under Added, with their tests and fixtures. Ref: README.md#use. Validated: `bash tests/trials/run.sh show`. Docs: updated README.md.
- **TASK-015** (refactor): Move the plugin to the root of the repository, the layout the installers of the other agents read: the skill at skills/progress, the Claude manifest at .claude-plugin/plugin.json, the marketplace entry with the source ./. Ref: README.md#install. Validated: `bash tests/run.sh`. Docs: updated README.md.
- **TASK-013** (test): Test the rule that a failed render leaves the status page as it was: a trial case where the renderer fails on --html and the page that was there must survive. Ref: plugin/skills/progress/SKILL.md#the-status-page---html. From: TASK-011. Validated: `bash tests/trials/run.sh htmlfail`. Docs: updated README.md.
- **TASK-011** (test): Test --html, --history and --rollup as agent commands: three trial cases that run each one headless and assert the page or the reply, and that nothing else was written. Ref: plugin/skills/progress/SKILL.md. Validated: `bash tests/trials/run.sh html history rollup`. Docs: updated README.md.
- **TASK-003** (test): Test the bars drawn by hand: a trial case where the agent may not run the script and its bars are compared with the output of the renderer. Ref: plugin/skills/progress/SKILL.md. Validated: `bash tests/trials/run.sh byhand`. Docs: updated README.md.
- **TASK-002** (test): Test --prospect with a headless trial: tests/trials/run.sh copies the sample fixture, runs /progress --prospect through the claude CLI and asserts the map it leaves. Ref: plugin/skills/progress/SKILL.md. Validated: `bash tests/trials/run.sh prospect`. Docs: updated README.md.

### Fixed

- **FIX-021** (fix): The changelog example of the skill printed 3 unreleased entries for the sample project where the rules count 5 tasks: an entry with Includes counts as the leaf IDs it lists. The example counts them now, and tests/test-examples.sh takes the three examples out of SKILL.md and runs them. Ref: plugin/skills/progress/SKILL.md#counting-with-a-shell. Validated: `bash tests/test-examples.sh`. Docs: updated README.md, plugin/skills/progress/SKILL.md.
- **FIX-014** (fix): After a failed render the agent tried to get the status page another way, from the real renderer behind the failing one: the skill now says to report the error and stop, and the htmlfail trial leaves that way open so that taking it fails the trial. Ref: plugin/skills/progress/SKILL.md#the-status-page---html. From: TASK-013. Validated: `bash tests/trials/run.sh htmlfail`. Docs: updated README.md.
- **FIX-012** (fix): The comment lines of /progress --history claimed a change of the planned share that the numbers do not show: tell the agent to comment only on what the rows print. Ref: plugin/skills/progress/SKILL.md. From: TASK-011. Validated: `bash tests/trials/run.sh history`. Docs: updated README.md.
