# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree

- [/] **TASK-022** · P1 · mid · Show with a trial that a plan which is not a checkbox list is transcribed into the Plan section of the map: a ledger fixture with status fields, and a ledger case of the trial harness that runs /progress on it
  - Done when: the ledger case checks Plan: none, the Transcribed from line, one task per work item with its ID and the marker of its status, no task for a sub-task checkbox, and the root row of bar 1; maps written by hand pass and fail it as they should; `bash tests/test-trials.sh`
  - Links: Ref: plugin/skills/progress/SKILL.md#steps
  - State: attempts 0/3; baseline 13 passing; branch todo/TASK-022-ledger-trial from main; next: build
- [ ] **TASK-023** · P1 · mid · Show with a trial that an issue tracker is taken as the plan on request: an issues case of the trial harness in which a stand-in gh command lists fixed issues and /progress transcribes them into the Plan section
  - Done when: the issues case checks Plan: none, one task per issue under its milestone with the markers of open, closed and not planned, and the root row of bar 1; maps written by hand pass and fail it as they should; `bash tests/test-trials.sh`
  - Links: Ref: plugin/skills/progress/SKILL.md#steps · Depends: TASK-022

