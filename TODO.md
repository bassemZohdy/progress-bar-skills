# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree







- [/] **TASK-013** · P1 · mid · Test the rule that a failed render leaves the status page as it was: a trial case where the renderer fails on --html and the page that was there must survive
  - Done when: with a renderer that fails on --html the earlier page is byte for byte the same, no temporary file is left and the reply reports the failure, and played by a script a direct redirect to the page fails the trial; `bash tests/trials/run.sh htmlfail`
  - Links: Ref: plugin/skills/progress/SKILL.md#the-status-page---html · From: TASK-011
  - State: attempts 0/3; baseline 34 passing; branch todo/TASK-013-trial-failed-render-keeps-page from main; next: build
