# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree

- [ ] **FEAT-017** · P1 · mid · A script-free edition of the plugin in lite/, for a plugin directory that accepts no script files: the same analysis and capability map, the bars counted and drawn by the agent from the rules, without the status page, the history, the roll-up and the check, and its skill text generated from the full skill so the two cannot drift apart
  - Done when: lite/ holds only Markdown, JSON and PNG files and none starts with #!, its skill is what the generator makes of the full skill and names no script and no script-only argument, its manifest has the version of the full plugin and validates, and the marketplace lists both plugins; `bash tests/test-lite.sh`
  - Links: Ref: README.md#install
  - State: branch todo/FEAT-017-script-free-edition from main; next: start FEAT-017
  - State: attempts 0/3; baseline 36 passing; branch todo/TASK-018-script-free-skill from main; next: build
