# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree

- [/] **FEAT-016** · P1 · mid · Package the skill for other agents and for the plugin directories: an Agent Plugins manifest (plugin.json) for Codex, Copilot and Cursor, a Gemini CLI extension manifest, frontmatter with only the fields of the Agent Skills specification, repository, homepage and an icon in the Claude manifest, and one install line per agent in the README
  - Done when: the three manifests agree on name and version and hold only the fields their formats allow, the frontmatter holds only specification fields, the icon is a square PNG of 512 to 2048 px, and the README names an install command for each agent; `bash tests/test-package.sh`
  - Links: Ref: README.md#install
  - State: attempts 0/3; baseline 35 passing; branch todo/FEAT-016-packages-for-other-agents from main; next: build
