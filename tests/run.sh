#!/usr/bin/env bash
# Tests of the repository. Run from anywhere: bash tests/run.sh
# The skill ships no script, so there is no program to test here. This file checks the layout, the
# manifests and the install routes.
cd "$(dirname "$0")/.." || exit 2
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }

if bash tests/test-package.sh; then ok "package"; else bad "package"; fi

# FEAT-032.1: Bar 1 names the plan forms beyond a TODO.md tree, so a project that tracks its plan
# in issues, milestones or a ledger is not read as having no plan.
bar1="$(tr -d '\r' < plugin/skills/progress/SKILL.md | sed -n '/^## Bar 1/,/^## Bar 2/p')"
if printf '%s\n' "$bar1" | grep -qi 'issue' && printf '%s\n' "$bar1" | grep -qi 'milestone' && printf '%s\n' "$bar1" | grep -qi 'ledger'; then ok "Bar 1 names issue exports, milestone files and ledgers as plans"; else bad "Bar 1 does not name issue exports, milestone files and ledgers"; fi

# FIX-033: when every plan item is finished, Bar 1 says that nothing open is planned, so ~100% is
# not read as the project being finished.
if printf '%s\n' "$bar1" | grep -qi 'nothing open is planned'; then ok "Bar 1 says that nothing open is planned when the plan is finished"; else bad "Bar 1 does not say that nothing open is planned"; fi

# FEAT-032.2: Bar 2 names the doc forms beyond a README or a docs folder.
bar2="$(tr -d '\r' < plugin/skills/progress/SKILL.md | sed -n '/^## Bar 2/,/^## Bar 3/p')"
if printf '%s\n' "$bar2" | grep -qi 'wiki' && printf '%s\n' "$bar2" | grep -qi 'generated'; then ok "Bar 2 names a wiki and generated docs as docs"; else bad "Bar 2 does not name a wiki and generated docs"; fi

# FIX-036: when the folder holds no code, Bar 2 says so and marks a capability built only where a plan
# file or the changelog marks it done, so every run and every agent gives the same answer.
if printf '%s\n' "$bar2" | grep -qi 'no code'; then ok "Bar 2 says what to do when the folder holds no code"; else bad "Bar 2 does not say what to do when the folder holds no code"; fi

rem="$(sed -n '/^## Remembering sizes/,$p' plugin/skills/progress/SKILL.md)"
if grep -Fq 'Never infer consent' <<< "$rem" && grep -Fq 'only with explicit approval' <<< "$rem"; then ok "scoped approval"; else bad "missing scoped approval"; fi

# FEAT-032.4: the skill names the forms the bars take, by where they will be seen.
top="$(tr -d '\r' < plugin/skills/progress/SKILL.md | sed -n '1,/^## Calls/p')"
if printf '%s\n' "$top" | grep -qi 'chat' && printf '%s\n' "$top" | grep -qi 'readme' && printf '%s\n' "$top" | grep -qi 'pull request' && printf '%s\n' "$top" | grep -qi 'status line'; then ok "the skill names chat, README, pull request and status line as output forms"; else bad "the skill does not name the four output forms"; fi

# FEAT-032.5: every bar is followed by a source line naming the files and counts it came from.
if printf '%s\n' "$top" | grep -qi 'source line'; then ok "the skill requires a source line under each bar"; else bad "the skill does not require a source line under each bar"; fi

if grep -Fq 'Ignore soft wraps' <<< "$top" && grep -Fq 'M = 2' <<< "$top"; then ok 'logical blocks'; else bad 'logical size rules'; fi

# TASK-041: the vision bar shows its items with their tags and lets the user correct any tag
# before the bar is shown or saved, so the vision figures are checkable, not the agent's alone.
bar3="$(tr -d '\r' < plugin/skills/progress/SKILL.md | sed -n '/^## Bar 3/,/^## Remembering sizes/p')"
if printf '%s\n' "$bar3" | grep -qi 'let the user correct any tag'; then ok "the vision bar lets the user correct its tags"; else bad "the vision bar does not let the user correct its tags"; fi

# TASK-042: the trial is repeatable in the repository: a sample project, a protocol, and a
# recorded run file with a results table, so the uplift claim can be checked and run again.
if [ -f tests/sample/README.md ] && [ -f tests/sample/TODO.md ] && [ -f tests/trial.md ]; then
  ok "the sample project and the trial protocol are checked in"
else
  bad "tests/sample or tests/trial.md is missing"
fi
trial="$(find tests -maxdepth 1 -name 'trial-*.md' | head -n 1)"
if [ -n "$trial" ] && tr -d '\r' < "$trial" | grep -q '| Agent | Mode |'; then
  ok "a recorded trial with a results table exists ($trial)"
else
  bad "no recorded trial with a results table under tests/"
fi

# TASK-034: the README holds a Features list with a size tag on each built capability, so a plain
# /progress can show the saved results with no new analysis.
feat="$(tr -d '\r' < README.md | sed -n '/^## Features/,/^## [^F]/p')"
if [ "$(printf '%s\n' "$feat" | grep -c '(\(S\|M\|L\) · built · 20')" -ge 11 ]; then ok "the README has a Features list with at least 11 tagged built capabilities"; else bad "the README has no Features list with 11 tagged built capabilities"; fi

# TASK-035: the README tells users of 0.1.0 that its PROGRESS.md map is no longer read.
if tr -d '\r' < README.md | grep -q 'PROGRESS\.md.*no longer read'; then ok "the README says the 0.1.0 PROGRESS.md map is no longer read"; else bad "the README has no note on the 0.1.0 PROGRESS.md map"; fi

# TASK-037: the README has a line, starting "Tried on", that names the agents the skill was run in and
# those it could not be run in, so a reader knows what was checked.
tried="$(tr -d '\r' < README.md | grep -m1 'Tried on')"
if [ -n "$tried" ] && (for a in 'Claude Code' Codex Gemini Copilot; do printf '%s\n' "$tried" | grep -q "$a" || exit 1; done); then ok "the README says in which agents the skill was run"; else bad "the README has no 'Tried on' line naming Claude Code, Codex, Gemini and Copilot"; fi

if grep -Eq '^Plan ~[0-9]+%' README.md; then bad "unexpected unvalidated saved Plan"; else ok "README avoids stale numbers"; fi

# TASK-039: the README does not say that the npx skills command was not run, since it was, and it says
# that skills.sh lists the skill.
if ! tr -d '\r' < README.md | grep -q 'npx skills. commands follow their documentation and were not run' && tr -d '\r' < README.md | grep -q 'skills.sh lists it'; then ok "the README says the npx skills install was run and skills.sh lists the skill"; else bad "the README still says the npx skills command was not run, or does not say skills.sh lists the skill"; fi

if [ "${1:-}" = --strict ] || ! command -v claude >/dev/null; then
  echo "SKIP optional Claude checks (offline mode or CLI absent)"
else
  if claude plugin validate plugin --strict && claude plugin validate .claude-plugin/marketplace.json; then ok "Claude"; else bad "Claude"; fi
fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
