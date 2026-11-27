# Active Backlog

## 🛤️ Lanes

- main: the default track
- sync: device sync

## 🌳 Task Tree

- [/] **FEAT-004** · P1 · mid · L · Sync notes between devices
  - Done when: two clients converge after offline edits; `npm test -- sync`
  - Links: Ref: docs/sync.md · Lane: sync
  - [x] **FEAT-004.1** · mid · Change log per note
    - Done when: every edit appends one record; `npm test -- sync/log`
  - [/] **FEAT-004.2** · high · Merge concurrent edits
    - Done when: two edits of one line keep both texts; `npm test -- sync/merge`
    - State: attempts 1/3; next: build
  - [ ] **FEAT-004.3** · mid · Sync command
    - Done when: `notes sync` exits 0 against a second client; `npm test -- sync/cli`
- [!] **FIX-005** · P0 · low · Search crashes on an empty index
  - Done when: search on a new store prints no results; `npm test -- search`
  - Blocked: needs a decision on the index format
- [ ] **FEAT-006** · P2 · mid · Export notes to PDF
  - Done when: an exported file opens as a PDF; `npm test -- export`
