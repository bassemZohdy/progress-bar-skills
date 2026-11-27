# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree


- [/] **FEAT-005** · P1 · mid · Add --json to the renderer: the three bars with their sub-sections, counts, weights and percentages as one JSON document for badges and dashboards
  - Done when: the JSON of the sample fixture carries the same counts and percentages as the text bars, parses as JSON, and a title with a quote or backslash stays valid; `bash tests/test-json.sh`
  - Links: Ref: README.md#the-renderer
  - State: attempts 0/3; baseline 23 passing; branch todo/FEAT-005-add-json-renderer-three from main; next: build
- [ ] **FEAT-006** · P2 · low · Add --strict to the check: with it a warning fails the run like a failure, so CI can stop on stale evidence or a finished plan item
  - Done when: a map with only warnings exits 0 without --strict and 1 with it, and a clean map exits 0 with it; `bash tests/test-strict.sh`
  - Links: Ref: README.md#the-renderer
