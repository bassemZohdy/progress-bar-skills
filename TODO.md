# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree

- [/] **TASK-020** · P1 · low · Give the plugin what a plugin directory lists: a display name, a support link and a privacy policy, as in todo-skills. PRIVACY.md says what the plugin collects (nothing), reads and writes
  - Done when: the Claude manifest has displayName, supportUrl and privacyPolicyUrl, the Codex interface has the same privacy address, PRIVACY.md exists at the address they name, and the Agent Plugins manifest still holds only the fields of its format; `bash tests/test-package.sh`
  - Links: Ref: README.md#install · From: TASK-019
  - State: attempts 0/3; baseline 12 passing; branch todo/TASK-020-listing-fields from main; next: build
