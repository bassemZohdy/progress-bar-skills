# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree


- [/] **FEAT-006** · P2 · low · Add --strict to the check: with it a warning fails the run like a failure, so CI can stop on stale evidence or a finished plan item
  - Done when: a map with only warnings exits 0 without --strict and 1 with it, and a clean map exits 0 with it; `bash tests/test-strict.sh`
  - Links: Ref: README.md#the-renderer
  - State: attempts 0/3; baseline 25 passing; branch todo/FEAT-006-add-strict-check-it from main; next: build
