# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree

- [/] **FIX-014** · P1 · mid · After a failed render the agent tried to get the status page another way, from the real renderer behind the failing one: tell it to report the error and stop, and open that way in the htmlfail trial so that taking it fails the trial
  - Done when: with a renderer that fails on --html and the real one beside it free to call, the earlier page is kept byte for byte and the real renderer was not asked for the page, and played by a script a call of the real renderer for the page fails the trial even when no page is written; `bash tests/trials/run.sh htmlfail`
  - Links: Ref: plugin/skills/progress/SKILL.md#the-status-page---html · From: TASK-013
  - State: attempts 0/3; baseline 34 passing; branch todo/FIX-014-failed-render-no-other-way from main; next: build
