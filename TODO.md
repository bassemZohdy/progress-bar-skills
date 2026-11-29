# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree

- [ ] **FEAT-032** · P1 · low · Close the roadmap gaps in the skill, still one Markdown file with no scripts
  - Done when: every leaf below is done and the skill holds no script; `bash tests/run.sh`
  - Links: Ref: README.md#roadmap
  - State: branch todo/FEAT-032-close-roadmap-gaps-in from main; next: build children
  - [x] **FEAT-032.1** · mid · Plan recognition: Bar 1 also reads issue exports, milestone files and ledgers with status fields
    - Done when: SKILL.md names these plan forms and tests/run.sh checks the rule is present; `bash tests/run.sh`
  - [x] **FEAT-032.2** · low · Docs recognition: Bar 2 also reads a wiki folder or generated docs
    - Done when: SKILL.md names these doc forms and tests/run.sh checks the rule is present; `bash tests/run.sh`
  - [x] **FEAT-032.3** · mid · Saving: with no features table, save in a status doc, a roadmap list or the README, else save nothing
    - Done when: SKILL.md orders these places, keeps the ask-once consent, and tests/run.sh checks the rule is present; `bash tests/run.sh`
  - [x] **FEAT-032.4** · mid · Output form: shape the bars for chat, README, pull request or one status line by where they will be seen
    - Done when: SKILL.md names the four forms and tests/run.sh checks the rule is present; `bash tests/run.sh`
  - [/] **FEAT-032.5** · mid · Checkable results: one line under each bar names the files and counts it came from
    - Done when: SKILL.md requires the source line and tests/run.sh checks the rule is present; `bash tests/run.sh`
    - State: attempts 0/3; baseline 12 passing; branch todo/FEAT-032.5-checkable-results-one-line from todo/FEAT-032-close-roadmap-gaps-in; next: read docs
- [ ] **FIX-033** · P1 · low · Bar 1 says "nothing open is planned" next to ~100% when every plan item is done, so a finished backlog is not read as a finished project
  - Done when: SKILL.md states the wording rule and tests/run.sh checks the rule is present; `bash tests/run.sh`
  - Links: Ref: plugin/skills/progress/SKILL.md
- [ ] **TASK-034** · P2 · low · Give the README a Features list tagging the 11 built capabilities, so a plain /progress shows saved results with no new analysis
  - Done when: README.md holds a Features list with a size tag on each built capability and tests/run.sh checks the list is present; `bash tests/run.sh`
- [ ] **TASK-035** · P2 · low · README migration note: the PROGRESS.md map of 0.1.0 is no longer read and can be deleted
  - Done when: README.md holds the note and tests/run.sh checks it is present; `bash tests/run.sh`
