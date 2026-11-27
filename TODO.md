# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree

- [/] **TASK-002** · P2 · mid · Test --prospect with a headless trial: tests/trials/run.sh copies the sample fixture, runs /progress --prospect through the claude CLI and asserts the map it leaves
  - Done when: the map still passes the check, every earlier ID is kept, at most 5 prospects are new and the dropped IDEA-004 is not proposed again; `bash tests/trials/run.sh prospect`
  - Links: Ref: plugin/skills/progress/SKILL.md
  - State: attempts 0/3; baseline 20 passing; branch todo/TASK-002-test-prospect-headless-trial from main; next: build
- [ ] **TASK-003** · P2 · mid · Test the bars drawn by hand: a trial case where the agent may not run the script and its bars are compared with the output of the renderer
  - Done when: the three root rows the agent draws for the sample fixture have the same cells and percentages as tests/expected/sample.txt; `bash tests/trials/run.sh byhand`
  - Links: Ref: plugin/skills/progress/SKILL.md · Depends: TASK-002
