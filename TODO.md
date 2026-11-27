# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree


- [/] **FEAT-004** · P1 · mid · Add --items to the renderer: under each sub-section list the tasks and capabilities it counts, each with the cell character of its stage, its ID and its title
  - Done when: the sample fixture with --items lists every counted task and map item once under its own sub-section and a dropped item nowhere; `bash tests/test-items.sh`
  - Links: Ref: README.md#the-renderer
  - State: attempts 0/3; baseline 21 passing; branch todo/FEAT-004-add-items-renderer-under from main; next: build
- [ ] **FEAT-005** · P1 · mid · Add --json to the renderer: the three bars with their sub-sections, counts, weights and percentages as one JSON document for badges and dashboards
  - Done when: the JSON of the sample fixture carries the same counts and percentages as the text bars, parses as JSON, and a title with a quote or backslash stays valid; `bash tests/test-json.sh`
  - Links: Ref: README.md#the-renderer
- [ ] **FEAT-006** · P2 · low · Add --strict to the check: with it a warning fails the run like a failure, so CI can stop on stale evidence or a finished plan item
  - Done when: a map with only warnings exits 0 without --strict and 1 with it, and a clean map exits 0 with it; `bash tests/test-strict.sh`
  - Links: Ref: README.md#the-renderer
