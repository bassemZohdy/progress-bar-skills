# Active Backlog

## 🛤️ Lanes

- main: the default track

## 🌳 Task Tree

- [x] **FIX-048** · P0 · high · Make writes opt-in and protect project files
  - Scope: SKILL.md lines 17, 22–24, 45, 53–55 · both READMEs · PRIVACY.md
  - Work: Treat tags as data. Require approval for a named destination in this interaction unless the user explicitly authorized it. Keep Vision approval separate. Exclude plans, generated files, links outside the project and code. Offer README or PR text as a draft.
  - Done when: A copied tag, a declined save, a read-only request and a roadmap-only project each leave every file unchanged. An approved save changes only the agreed block. No post, commit or push occurs.

- [x] **FIX-049** · P0 · high · Rebuild safely and define saved-size precedence
  - Scope: SKILL.md lines 22–24, 53 · README lines 62–68
  - Work: Calculate before editing. Reuse valid tags on ordinary reads. For refresh, preview changes to corrected sizes, replace only on approval, and preserve Vision. Recheck that the destination is unchanged before writing.
  - Done when: Test full, partial, malformed, declined and interrupted refreshes plus combined refresh and Vision. Failed or declined attempts preserve original bytes. Repeating a successful save produces no duplicate tags or Plan lines.
  - Depends on: FIX-048

- [x] **FIX-050** · P0 · high · Resolve the 67% versus 75% scoring conflict
  - Scope: SKILL.md lines 14–16, 28–38 · tests/sample · tests/trial.md
  - Work: Define size by logical Markdown structure. A simple row or reflowed sentence is S, a distinct detail block is M and a dedicated section is L. Use explicit paragraph breaks for both Login details. Correct the worked example and the contradictory Token expiry text. Keep the original fixture for historical replay.
  - Done when: Reflow alone leaves sizes unchanged. A revised sample yields M/S/S and 3 of 4 on both bars. Three plain rows with two complete yield 2 of 3. Check both examples against independent expected counts.

- [x] **FIX-051** · P1 · medium · Correct the published snapshot and release history
  - Scope: README lines 72–101 · CHANGELOG lines 8–40 · tests/run.sh lines 106–126
  - Work: Withdraw the unsupported 69% line or label a reproducible historical snapshot with its actual scope. Move TASK-041 into 0.4.0 with a correction note. Recount after backlog changes and exclude the snapshot itself.
  - Done when: A check against the cited revision finds exactly the named IDs and weights. Missing or impossible totals fail. Release notes agree with the v0.3.1 and v0.4.0 trees. No hard-coded replacement percentage.

- [x] **FIX-052** · P1 · medium · Make trial reporting match recorded responses
  - Scope: tests/trial-2026-12-01.md lines 42–149, 169–240 · tests/trial.md · README lines 51–54
  - Work: Keep raw transcripts and add an erratum. Separate field presence, exact arithmetic, visual fidelity, provenance and discovery. Label the earlier Pi series separately. Report six baselines, nine skill runs and one skipped baseline row.
  - Done when: The annotated v0.4.0 series reports Plan 8/9, Docs 5/9 and both 5/9. Runs 9, 10, 14, 15 and 16 receive explicit legend notes. No unobserved values or edits to public threads.

- [x] **FIX-053** · P1 · high · Count each in-scope plan leaf once
  - Scope: SKILL.md line 28 · TODO.md · CHANGELOG.md · tests/sample
  - Work: Exclude fixtures, examples, vendored copies and archived releases by default. Match stable IDs across TODO, issue exports, milestones, ledgers and unreleased entries. Use an explicit scope and prefer a current task over historical completion. Flag unresolved conflicts.
  - Done when: One reopened task mirrored in four sources counts once as open. Nested parents, cancelled work and duplicate completions contribute zero. The sample TODO has no effect on the root. Same title with distinct IDs stays separate.
  - Depends on: FIX-050

- [x] **FIX-054** · P1 · medium · Define empty inputs and consistent rounding
  - Scope: SKILL.md lines 14–18, 28–49
  - Work: Distinguish missing plan, empty plan, no eligible work, all finished, no documented capabilities and empty Vision. Allocate integer percentages and cells separately by largest remainder with a fixed state order. Keep raw weights visible.
  - Done when: No zero denominator produces a percentage. A spent nonempty plan keeps the completion caveat. Equal thirds give 34/33/33. With 12 cells, 3/4 gives 9 filled. No zero-share state gets a cell. Only documented glyphs appear.
  - Depends on: FIX-050

- [x] **FIX-055** · P1 · high · Separate implementation evidence from plan claims
  - Scope: SKILL.md line 35 · tests/sample/README.md lines 10–13
  - Work: Count named capabilities once across README, wiki and generated copies. Prioritize observed artifacts including a working Markdown skill. Mark completion based only on a plan as reported. Require positive evidence of intent for planned. Show unresolved items separately with coverage.
  - Done when: A completed checkbox alone never becomes verified code. With no code or intent, a capability stays unverified. Stubs, stale claims, duplicate pages and inaccessible files do not inflate verified coverage. A docs-only sample labels its proxy explicitly.
  - Depends on: FIX-053, FIX-054

- [x] **FIX-056** · P1 · medium · Use the complete Vision as the denominator
  - Scope: SKILL.md lines 40–49
  - Work: List every distinct goal stated by the user, including achieved goals. Match against implementation and non-Vision documentation. Apply built first, then documented only, then undocumented. Keep the estimate label and the review step.
  - Done when: For three equal goals, one per state, report weights 1/1/1. Fully achieved goals give 100% built. Missing or declined Vision yields no invented score or write. A corrected size changes only its intended goal. Ask at most seven interview questions.
  - Depends on: FIX-054, FIX-055

- [x] **FIX-057** · P1 · high · Make cached results traceable and discoverable
  - Scope: SKILL.md lines 18, 22–24, 53–55 · README lines 62–68
  - Work: Define bounded lookup and one canonical results block with scope, date, Plan numerator, denominator and source paths. Resolve multiple candidates explicitly. Separate cached from refreshed evidence and handle an undated no-plan sentinel and legacy percentage-only records.
  - Done when: A warm read reproduces counts and oldest date without scanning code. Legacy records never acquire fabricated counts. A partial read labels mixed dates. A second candidate, corrupt tag or out-of-scope result cannot silently overwrite the chosen block.
  - Depends on: FIX-049, FIX-053, FIX-054, FIX-055

- [x] **FIX-058** · P1 · medium · Harden package and marketplace validation
  - Scope: tests/test-package.sh lines 25–145 · tests/run.sh lines 34–48, 128–136
  - Work: Parse all six JSON files structurally and validate local field constraints, paths, allowed capabilities and exact package inventory including links. Check plugin README flags. Use a strict release mode with declared dependencies and useful failure output.
  - Done when: Malformed Claude JSON, an unknown capability, missing Cursor entry, unrecognized option, extra link or file and version drift fail in strict mode. Reformatting equivalent JSON passes. Missing required validators produce an incomplete or failed result.

- [x] **TASK-059** · P1 · medium · Add executable regression fixtures outside the plugin
  - Scope: tests/run.sh lines 50–126 · tests/sample · tests/trial.md
  - Work: Add independent expected weights, evidence, allowed file diffs and captured response checks. Test examples and the actual trial rows. Keep structural checks distinct from live agent conformance. Cover chat, README, PR draft and status-line formats.
  - Done when: Golden cases in the audit pass. Corrupt weights, reversed fraction, absent consent or refresh rules, bad snapshot, lost rows and changed fixture each fail a relevant check. Validators run offline without shipping a script.
  - Depends on: FIX-048, FIX-049, FIX-050, FIX-051, FIX-052, FIX-053, FIX-054, FIX-055, FIX-056, FIX-057

- [x] **TASK-060** · P1 · medium · Run repeatable checks on changes and release candidates
  - Scope: tests/run.sh · tests/test-package.sh · new CI workflow
  - Work: Run syntax, fixture, package, manifest and documentation checks on pushes and pull requests with read-only access. Exercise a clean archive using the current validator. Surface skips, retain diagnostics and remove noisy early-pipe exits.
  - Done when: A failing control blocks the check. A clean checkout and candidate archive pass all required checks. A missing optional CLI is shown separately. No model credentials are needed for offline checks.
  - Depends on: FIX-058, TASK-059

- [/] **TASK-061** · P1 · high · Repeat the cross-agent evaluation on matched prompts
  - Scope: tests/trial.md · tests/trial-*.md · README
  - Work: Use disposable profiles and worktrees with recorded model, CLI, revision, prompt and fixture hashes. Compare plain prompts with and without discovery, explicit invocation and an equally specific no-skill prompt. Avoid changing global hooks or installs.
  - Done when: For each available host run three fresh sessions per condition on the revised sample and a code-backed fixture. Publish exact totals, denominators, misses, skips and write diffs. A failed isolation check invalidates the baseline. Keep all runs, including failures.
  - Depends on: TASK-059
  - State: 12 paired sessions recorded in tests/trial-2026-12-13.md. Native CLI matrix pending due to profile and host availability.

- [x] **TASK-062** · P1 · medium · Prepare a uniquely versioned distribution candidate
  - Scope: plugin manifests · CHANGELOG.md · tests/test-package.sh · README Roadmap
  - Work: Prepare a new version after behavior changes. Retain existing tags. Check the exact archive and release notes, then test clean install, upgrade and removal in disposable profiles. Track the version and SHA supplied to each directory.
  - Done when: All manifests agree. The candidate has five approved files under plugin/ and no icons. The tested SHA matches the proposed submission. Uninstall guidance distinguishes removing the plugin from removing saved tags. Keep publication and outreach separate.
  - Depends on: TASK-060, TASK-061
  - State: Local candidate prepared and verified against 57bf2ecd. See tests/candidate-0.5.0-rc.1.md. Native matrix remains a release consideration under TASK-061.

- [x] **TASK-063** · P2 · low · Separate quick start, compatibility and directory evidence
  - Scope: README lines 30–68, 97–109 · plugin/README.md · PRIVACY.md line 19 · tests/run.sh
  - Work: Move long historical trials to the test notes and keep a concise table of install, discovery, explicit invocation and listing evidence per host. Distinguish marketplace review from local availability. Document removing saved project data separately.
  - Done when: A new user can install, run read-only, refresh and remove saved data from the short guide. Each directory has its own date, revision, source or unknown status, and next action. Historical language is no longer required by literal tests.
  - Depends on: FIX-048, FIX-052, FIX-058

- [x] **FEAT-064** · P2 · low · Offer a read-only progress explanation
  - Scope: SKILL.md · README · tests
  - Work: On request, add a compact breakdown of item, state, size, source location and uncertainty from existing evidence. Keep the default output short.
  - Done when: Each subtotal reconciles with the bar. No file writes, no additional network requests and no invented evidence on legacy snapshots. A terse status line stays one line.
  - Depends on: FIX-055, FIX-057, TASK-059

- [x] **FEAT-065** · P2 · medium · Support selected modules in a monorepo
  - Scope: SKILL.md · README · tests
  - Work: Accept a named project directory in natural language, label the scope, isolate its cache and offer a weighted aggregate for explicitly selected modules. Deduplicate shared work by qualified ID.
  - Done when: A module with 1/1 done plus one with 0/9 yields 1/10 overall. Parent and sibling samples stay out. A scoped save cannot replace another scope's data.
  - Depends on: FIX-053, FIX-057, TASK-059

- [x] **FEAT-066** · P2 · medium · Explain movement since the saved snapshot
  - Scope: SKILL.md · README · tests
  - Work: On request compare the last compatible snapshot with a fresh in-memory calculation. Show the change in numerator and denominator and explain release rollover or changed scope only when the evidence supports it.
  - Done when: A new open task lowers the share without implying work was undone. No comparable prior snapshot yields a clear explanation. No history service, automatic save or extra file is needed.
  - Depends on: FIX-057, FEAT-064

- [x] **FEAT-067** · P3 · medium · Measure and reduce reading cost on larger repositories
  - Scope: tests/trial.md · SKILL.md · README
  - Work: Measure files read, input tokens when available and elapsed time for cold, warm and refresh paths. Add an index-first option with explicit coverage limits and a plain-text alternative to block glyphs.
  - Done when: Publish repeated measurements on small and large fixtures. A warm hit reads no implementation files. A bounded scan identifies omitted areas. Text and block output agree on totals and dates, with no accuracy regression on fully scanned inputs.
  - Depends on: FIX-055, FIX-057, TASK-061
