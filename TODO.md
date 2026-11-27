# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree

- [/] **TASK-018** · P1 · mid · Make the skill script-free, as its one edition: the agent counts and draws the bars from the rules of the skill, with short inline examples for counting where a shell exists. Remove the scripts and with them the status page, the bars over time, the roll-up, the JSON and one-line output, the item lists and the check (FEAT-001 and FEAT-004 to FEAT-010 of the changelog), their tests and their fixtures
  - Done when: no script is left under skills/, the skill and the README name no script file and none of the removed arguments, the manifests agree with the skill, and an agent without a shell draws the rows of the sample project with the cells, percentages and counts of tests/expected/sample.txt; `bash tests/trials/run.sh show`
  - Links: Ref: README.md#use
  - State: attempts 0/3; baseline 36 passing; branch todo/TASK-018-script-free-skill from main; next: build
