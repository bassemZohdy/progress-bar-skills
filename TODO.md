# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree







- [/] **TASK-011** · P1 · mid · Test --html, --history and --rollup as agent commands: three trial cases that run each one headless and assert the page or the reply, and that nothing else was written
  - Done when: the html case finds the page the renderer prints at the default path, no temporary file left and the map untouched, and the history and rollup cases find every line of the script output in the reply, at most three lines after it and no file changed; `bash tests/trials/run.sh html history rollup`
  - Links: Ref: plugin/skills/progress/SKILL.md
  - State: attempts 0/3; baseline 32 passing; branch todo/TASK-011-trial-html-history-rollup from main; next: build
