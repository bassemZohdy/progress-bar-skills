# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree




- [/] **FEAT-008** · P1 · mid · Add progress-history.sh: the three bars over time, one row per commit of the map or its plan sources where a number changed, plus the working tree; /progress --history shows it
  - Done when: in a scratch repository with four commits the rows carry the percentages of each commit oldest first, unchanged commits collapse, --daily keeps the last commit of a day, and a folder without git fails; `bash tests/test-history.sh`
  - Links: Ref: README.md#the-renderer
  - State: attempts 0/3; baseline 27 passing; branch todo/FEAT-008-add-progress-history-sh from main; next: build
