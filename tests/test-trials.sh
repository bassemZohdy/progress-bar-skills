#!/usr/bin/env bash
# FIX-012: the assertions of the history trial, checked on replies written by hand (TRIAL_REPLY of
# tests/trials/run.sh), so that no agent starts. A reply that keeps the rules of /progress --history
# passes; a reply that breaks one fails on the assertion made for it.
cd "$(dirname "$0")/.." || exit 2
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }
if ! command -v git >/dev/null 2>&1; then
  echo "SKIP the history trial needs git, which this machine lacks"
  echo "0 passed, 0 failed, 1 skipped"
  [ -z "${CI:-}" ]; exit $?
fi
tmp="$(mktemp -d)" || exit 2
trap 'rm -rf "$tmp"' EXIT

# No agent may start from here, whatever happens to the harness: a claude that only leaves a mark
# stands before the real one on the PATH.
mkdir "$tmp/bin"
printf '%s\n' '#!/bin/sh' "echo called >> \"$tmp/agent-started\"" 'exit 97' > "$tmp/bin/claude"
chmod +x "$tmp/bin/claude"
PATH="$tmp/bin:$PATH"; export PATH

# reply <name> <line after the output>...   A reply whose code block is the output of the script.
reply() {
  local name="$1"; shift
  { printf '%s\n' '```text' '@OUTPUT@' '```' ''; printf '%s\n' "$@"; } > "$tmp/$name.md"
}
# trial <name>   Runs the history trial on that reply; the folder a failed trial keeps is removed.
trial() {
  TRIAL_REPLY="$tmp/$1.md" bash tests/trials/run.sh history > "$tmp/out.txt" 2>&1; rc=$?
  kept="$(sed -n 's/^kept: //p' "$tmp/out.txt")"
  case "$kept" in */tmp.*) rm -rf "$kept" ;; esac
}
fails() { grep -c '^FAIL ' "$tmp/out.txt"; }
show() { sed -n '1,12p' "$tmp/out.txt"; }
SHARE='^FAIL the lines after it name a planned, not-planned or prospect share'

L1='- Bar 1 grew once, at the second commit: 5 to 6 of 10 tasks, 50% to 60%.'
L2='- Bars 2 and 3 grew at the third commit: built share went from 16% to 26% of the documented capabilities and from 14% to 20% of the potential.'
L3='- The scope stayed the same throughout (10 plan tasks, 10 documented items, 14 with prospects), so every change is progress and nothing dropped.'

# 1. A reply that shows the output and three lines on what the numbers say passes, and it is the
#    reply written by hand that was checked.
reply good "$L1" "$L2" "$L3"
trial good
if [ "$rc" -eq 0 ] && [ "$(fails)" = 0 ] && grep -q '^ok   the first code block of the reply is the history' "$tmp/out.txt"; then ok "a reply that keeps the rules passes"; else bad "the good reply: exit $rc"; show; fi
if grep -q '^TRIAL_REPLY is set: no agent starts' "$tmp/out.txt" && grep -q 'passed, 0 failed (TRIAL_REPLY: a reply written by hand, no agent ran)$' "$tmp/out.txt"; then ok "the output says that no agent ran"; else bad "the output does not say that the reply was written by hand"; show; fi

# 2. The reply of the trial of 2026-11-27: it read a cell that moved as a change of the planned
#    share, which stood at 37% before and after. The history prints no such number. Each way of
#    naming a share the rows do not print fails on its own.
share() {  # share <name> <the line that names a share>
  reply "$1" "$L1" "$2" "$L3"
  trial "$1"
  if [ "$rc" -eq 1 ] && [ "$(fails)" = 1 ] && grep -q "$SHARE" "$tmp/out.txt"; then ok "fails the trial: $2"; else bad "exit $rc, $(fails) failed for: $2"; show; fi
}
share s1 '- In bar 2 the planned share also grew.'
share s2 '- Less is left documented but not planned in bar 2.'
share s3 '- The Planned Share of bar 2 grew by a cell.'
share s4 '- The share of planned capabilities grew, and in bar 3 the prospect share shrank.'
# The words alone do not fail it: tasks are planned, and bar 1 is the plan.
reply words "$L1" "$L2" '- Nothing new was planned: the 10 planned tasks of bar 1 PLAN are the same in every row.'
trial words
if [ "$rc" -eq 0 ]; then ok "a line about planned tasks passes"; else bad "the planned-tasks reply: exit $rc"; show; fi

# 3. A fourth line after the output fails.
reply four "$L1" "$L2" "$L3" '- One more thought.'
trial four
if [ "$rc" -eq 1 ] && [ "$(fails)" = 1 ] && grep -q '^FAIL 4 lines follow the output' "$tmp/out.txt"; then ok "a fourth line fails the trial"; else bad "the four-line reply: exit $rc, $(fails) failed"; show; fi

# 4. Rows that are not the rows of the script fail, in a block or without one.
printf '%s\n' '```text' 'date        commit   1 PLAN' '2026-10-01  abc1234  50% 5/10' '```' '' "$L1" > "$tmp/retyped.md"
trial retyped
if [ "$rc" -eq 1 ] && grep -q '^FAIL the first code block of the reply is not the history' "$tmp/out.txt"; then ok "retyped rows fail the trial"; else bad "the retyped reply: exit $rc"; show; fi
printf '%s\n' '@OUTPUT@' '' "$L1" > "$tmp/noblock.md"
trial noblock
if [ "$rc" -eq 1 ] && grep -q '^FAIL the reply has no code block' "$tmp/out.txt"; then ok "an output outside a code block fails the trial"; else bad "the reply without a block: exit $rc"; show; fi

# 5. A reply file that does not exist is not a failed trial: the trial could not run.
trial none
if [ "$rc" -eq 2 ] && grep -q '^cannot run: TRIAL_REPLY names no file' "$tmp/out.txt"; then ok "a missing reply file is exit 2"; else bad "missing reply file: exit $rc"; show; fi

# 6. None of this started an agent.
if [ ! -e "$tmp/agent-started" ]; then ok "no agent was started"; else bad "the claude command was called $(grep -c . "$tmp/agent-started") time(s)"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
