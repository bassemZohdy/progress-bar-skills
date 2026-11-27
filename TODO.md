# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree

- [/] **TASK-019** · P1 · low · Put the plugin in plugin/, as in the owner's other skill repositories: the manifests, the icon and the skill in that folder, the tests outside it, so that a plugin directory that accepts no code can take the folder. With it a Codex manifest and marketplace file as in todo-skills; the Gemini extension manifest goes, since an extension needs its skills at the root
  - Done when: plugin/ holds only Markdown, JSON and PNG files and none starts with #!, the marketplace files point at it, the manifests in it agree, and the README has an install command per agent; `bash tests/test-package.sh`
  - Links: Ref: README.md#install · From: TASK-015
  - State: attempts 0/3; baseline 12 passing; branch todo/TASK-019-plugin-folder from main; next: build
