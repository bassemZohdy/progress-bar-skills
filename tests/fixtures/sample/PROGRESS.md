# Progress Map

- Plan: TODO.md, CHANGELOG.md
- Docs: README.md, docs/
- Updated: 2026-11-20

## 📚 Documented

### Notes

- [x] **DOC-001** · M · Create, edit and delete notes from the command line
  - Source: README.md#features · Evidence: src/notes.js, tests/notes.test.js
- [x] **DOC-002** · S · Tag notes and filter by tag
  - Source: README.md#features · Evidence: src/tags.js
- [ ] **DOC-003** · M · Attach files to a note
  - Source: README.md#features

### Search

- [x] **DOC-004** · M · Full-text search
  - Source: README.md#features · Evidence: src/search.js
- [ ] **DOC-005** · S · Search by date range
  - Source: docs/search.md#filters

### Sync

- [>] **DOC-006** · L · Sync notes between devices
  - Source: docs/sync.md · Plan: FEAT-004
- [ ] **DOC-007** · L · End-to-end encryption of synced notes
  - Source: docs/sync.md#encryption

#### Conflicts

- [>] **DOC-008** · M · Merge concurrent edits without losing text
  - Source: docs/sync.md#conflicts · Plan: FEAT-004.2

### Export

- [>] **DOC-009** · M · Export notes to PDF
  - Source: README.md#export · Plan: FEAT-006
- [ ] **DOC-010** · S · Export to Markdown files
  - Source: README.md#export

## 🔭 Prospects

### Sync

- [?] **IDEA-001** · XL · Shared notebooks for teams
  - Why: the change log per note already records an author for every edit (FEAT-004.1)

### Search

- [?] **IDEA-002** · L · Semantic search over note text
  - Why: the index in src/search.js stores whole notes, so an embedding column fits the same table

### Integrations

- [?] **IDEA-003** · M · Editor plug-in that opens notes in place
  - Why: every command already prints JSON on request
- [-] **IDEA-004** · L · Web clipper
  - Why: a browser extension could post to the same store
  - Note: dropped by the owner 2026-11-12, out of scope
- [x] **IDEA-005** · S · Shell completion
  - Why: the commands are declared in one table
  - Evidence: src/completion.js
