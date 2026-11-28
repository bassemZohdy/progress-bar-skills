#!/usr/bin/env bash
# TASK-018: the comparison of the show trial, checked without an agent. The trial is given replies
# written by hand (TRIAL_REPLY of tests/trials/run.sh): one that holds the reference rows passes,
# also with other labels and another order; one with a wrong cell, percentage or count fails.
cd "$(dirname "$0")/.." || exit 2
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }
tmp="$(mktemp -d)" || exit 2
trap 'rm -rf "$tmp"' EXIT
REF=tests/expected/sample.txt

# No agent may start from here, whatever happens to the harness: a claude that only leaves a mark
# stands before the real one on the PATH.
mkdir "$tmp/bin"
printf '%s\n' '#!/bin/sh' "echo called >> \"$tmp/agent-started\"" 'exit 97' > "$tmp/bin/claude"
chmod +x "$tmp/bin/claude"
PATH="$tmp/bin:$PATH"; export PATH

# The folder a failed trial keeps is removed.
sweep() {
  kept="$(sed -n 's/^kept: //p' "$tmp/out.txt")"
  case "$kept" in */tmp.*) rm -rf "$kept" ;; esac
}
fails() { grep -c '^FAIL ' "$tmp/out.txt"; }
has() { grep -q "^FAIL $1" "$tmp/out.txt"; }
show() { sed -n '1,14p' "$tmp/out.txt"; }
# reply <name> <command that prints the rows>   A reply with those rows in a code block.
reply() { { echo '```text'; eval "$2"; echo '```'; echo; echo 'Bar 3 is an estimate.'; } > "$tmp/$1.md"; }
trial() {  # trial <name>   Runs the show trial on that reply.
  TRIAL_REPLY="$tmp/$1.md" bash tests/trials/run.sh show > "$tmp/out.txt" 2>&1; rc=$?
  sweep
}
plain() { tr -d '\r' < "$REF"; }

# 1. The reference rows themselves pass, and the output says that no agent ran.
printf '%s\n' '```text' '@OUTPUT@' '```' '' 'Bar 3 is an estimate.' > "$tmp/good.md"
trial good
if [ "$rc" -eq 0 ] && [ "$(fails)" = 0 ] && grep -q '^ok   bar 2: the cells, percentages and counts of its 6 rows match the reference' "$tmp/out.txt"; then ok "the reference rows pass"; else bad "the good reply: exit $rc, $(fails) failed"; show; fi
if grep -q '^TRIAL_REPLY is set: no agent starts' "$tmp/out.txt" && grep -q 'passed, 0 failed (TRIAL_REPLY: a reply written by hand, no agent ran)$' "$tmp/out.txt"; then ok "the output says that no agent ran"; else bad "the output does not say that the reply was written by hand"; show; fi

# 2. Other labels, other spacing and another order of the rows still pass: what counts is the
#    cells, the percentages and the counts.
reply loose 'plain | sed "s/^  Notes  */  Notes area /; s/^1 PLAN  */1 PLAN /; s/FEAT-004 Sync notes bet…/FEAT-004 Sync notes between devices/" | awk "NR == 4 { held = \$0; next } NR == 6 { print; print held; next } { print }"'
trial loose
if [ "$rc" -eq 0 ] && [ "$(fails)" = 0 ]; then ok "other labels and another order of the rows pass"; else bad "the loose reply: exit $rc, $(fails) failed"; show; fi

#    A block of something else before the bars, and a label that starts with a digit, pass too.
{ printf '%s\n' 'I read these files:' '```text' 'TODO.md' 'CHANGELOG.md' '```' '' '```text'; plain | sed 's/^  main  /  2 main/'; printf '%s\n' '```'; } > "$tmp/blocks.md"
trial blocks
if [ "$rc" -eq 1 ] && [ "$(fails)" = 1 ] && has 'bar 1: rows differ'; then ok "a row under another first word fails, and only on its bar (a block before the bars is passed over)"; else bad "the reply with two blocks: exit $rc, $(fails) failed"; show; fi
{ printf '%s\n' '```text' 'TODO.md' '```' '' '```text'; plain; printf '%s\n' '```'; } > "$tmp/two.md"
trial two
if [ "$rc" -eq 0 ] && [ "$(fails)" = 0 ]; then ok "a block of something else before the bars passes"; else bad "the reply with a block before the bars: exit $rc, $(fails) failed"; show; fi
# Two rows with their names swapped have the right numbers under the wrong names.
reply swapped 'plain | sed "10s/^  Notes /  Xearch/; 11s/^  Search/  Notes /; 10s/^  Xearch/  Search/"'
trial swapped
if [ "$rc" -eq 1 ] && [ "$(fails)" = 1 ] && has 'bar 2: rows differ'; then ok "two rows with their names swapped fail the trial"; else bad "the reply with swapped names: exit $rc, $(fails) failed"; show; fi

# 3. A wrong percentage, a wrong cell and a wrong count each fail, on the bar they are in.
reply percent 'plain | sed "10s/60%/61%/"'
trial percent
if [ "$rc" -eq 1 ] && [ "$(fails)" = 1 ] && has 'bar 2: rows differ'; then ok "a wrong percentage fails the trial"; else bad "the reply with a wrong percentage: exit $rc, $(fails) failed"; show; fi
reply cell 'plain | sed "17s/░/▒/"'
trial cell
if [ "$rc" -eq 1 ] && [ "$(fails)" = 1 ] && has 'bar 3: rows differ'; then ok "a wrong cell fails the trial"; else bad "the reply with a wrong cell: exit $rc, $(fails) failed"; show; fi
reply count 'plain | sed "3s/6\/10 tasks done/7\/10 tasks done/"'
trial count
if [ "$rc" -eq 1 ] && [ "$(fails)" = 1 ] && has 'bar 1: rows differ'; then ok "a wrong count fails the trial"; else bad "the reply with a wrong count: exit $rc, $(fails) failed"; show; fi

# 4. A missing row fails twice: the number of rows, and the bar it belongs to.
reply short 'plain | sed "11d"'
trial short
if [ "$rc" -eq 1 ] && [ "$(fails)" = 2 ] && has 'the reply has 17 rows of bars, the reference 18' && has 'bar 2: rows differ'; then ok "a missing row fails the trial"; else bad "the reply with a missing row: exit $rc, $(fails) failed"; show; fi

# 5. Rows outside a code block are not the bars of the reply.
plain > "$tmp/noblock.md"
trial noblock
if [ "$rc" -eq 1 ] && has 'the reply has no code block'; then ok "rows outside a code block fail the trial"; else bad "the reply without a block: exit $rc"; show; fi

# 6. A reply file that does not exist, or a reply for another case, is not a failed trial: the
#    trial could not run.
trial none
if [ "$rc" -eq 2 ] && grep -q '^cannot run: TRIAL_REPLY names no file' "$tmp/out.txt"; then ok "a missing reply file is exit 2"; else bad "missing reply file: exit $rc"; show; fi
TRIAL_REPLY="$tmp/good.md" bash tests/trials/run.sh prospect > "$tmp/out.txt" 2>&1; rc=$?
if [ "$rc" -eq 2 ] && grep -q '^cannot run: TRIAL_REPLY is for the show and ledger trials only' "$tmp/out.txt"; then ok "a reply for the prospect trial is exit 2"; else bad "TRIAL_REPLY with prospect: exit $rc"; show; fi

# TASK-022: the checks of the ledger trial, on maps written by hand (TRIAL_MAP of the harness):
# the map a right run leaves for tests/fixtures/ledger passes, and a map that is wrong in one
# point fails on that point.
good_map() {
  printf '%s\n' '# Progress Map' '' '- Plan: none' '- Docs: README.md' "- Updated: $(date +%F)" '' '## 🗺️ Plan' '' 'Transcribed from PLAN.md' ''
  printf '%s\n' '### Milestone 1: Read feeds' '' '- [x] **WP-01** Fetch a feed' '- [x] **WP-02** Parse RSS and Atom' '- [/] **WP-03** Store entries' ''
  printf '%s\n' '### Milestone 2: Stay current' '' '- [!] **WP-04** Refresh on a schedule' '- [ ] **WP-05** Mark entries read' '- [-] **WP-06** OPML import' '- [x] **WP-07** Keyboard navigation' ''
  printf '%s\n' '### Milestone 3: Share' '' '- [ ] **WP-08** Export starred entries' ''
  printf '%s\n' '## 📚 Documented' '' '### Feeds' '' '- [x] **DOC-001** · M · Subscribe to an RSS or Atom feed' '  - Source: README.md#features · Evidence: src/parse.js, tests/parse.test.js'
  printf '%s\n' '- [>] **DOC-002** · M · Refresh all feeds on a schedule' '  - Source: README.md#features · Plan: WP-04' '' '## 🔭 Prospects' '' '### Feeds' ''
  printf '%s\n' '- [?] **IDEA-001** · M · Import the feeds of another reader' '  - Why: src/parse.js already reads both feed formats'
}
printf '%s\n' '```text' '@OUTPUT@' '```' '' 'Bar 3 is an estimate.' > "$tmp/lgood.md"
# ledger <name of the map> [name of the reply]   Runs the ledger trial on that map and reply; with
# the name "none" no map is given.
ledger() {
  if [ "$1" = "none" ]; then TRIAL_REPLY="$tmp/${2:-lgood}.md" bash tests/trials/run.sh ledger > "$tmp/out.txt" 2>&1; rc=$?
  else TRIAL_REPLY="$tmp/${2:-lgood}.md" TRIAL_MAP="$tmp/$1.map" bash tests/trials/run.sh ledger > "$tmp/out.txt" 2>&1; rc=$?; fi
  sweep
}
# only <start of the one line that must fail>
only() { [ "$rc" -eq 1 ] && [ "$(fails)" = 1 ] && has "$1"; }

# 8. The right map with the rows of the reference passes every check.
good_map > "$tmp/right.map"
ledger right
if [ "$rc" -eq 0 ] && [ "$(fails)" = 0 ] && grep -q '^ok   the Plan section has one task for each of the 8 work items, and no other checkbox' "$tmp/out.txt" && grep -q '^ok   bar 1: the cells, percentages and counts of its 4 rows match the reference' "$tmp/out.txt"; then ok "ledger: the right map passes"; else bad "ledger, the right map: exit $rc, $(fails) failed"; show; fi

# 9. A checkbox of a checklist taken as a task, a work package left out, a wrong marker and a
#    task under the wrong heading each fail, on their own check.
good_map | awk '{ print } /\*\*WP-02\*\*/ { print "  - [x] RSS 2.0"; print "  - [ ] JSON Feed" }' > "$tmp/sub.map"
ledger sub
if only 'the tasks of the Plan section: missing \[\], not a work item \[? ? \]'; then ok "ledger: checkboxes of a checklist taken as tasks fail"; else bad "ledger, the map with sub-tasks: exit $rc, $(fails) failed"; show; fi
good_map | grep -v -F '**WP-06**' > "$tmp/gone.map"
ledger gone
if only 'the tasks of the Plan section: missing \[WP-06 \]'; then ok "ledger: a cancelled work package left out fails"; else bad "ledger, the map without WP-06: exit $rc, $(fails) failed"; show; fi
good_map | sed 's/^- \[!\] \*\*WP-04\*\*/- [ ] **WP-04**/' > "$tmp/marker.map"
ledger marker
if only 'markers: WP-04 is \[ \], blocked is \[!\]'; then ok "ledger: a blocked work package marked open fails"; else bad "ledger, the map with a wrong marker: exit $rc, $(fails) failed"; show; fi
good_map | sed 's/^- \[x\] \*\*WP-07\*\*/- [ ] **WP-07**/' > "$tmp/done.map"
ledger done
if only 'markers: WP-07 is \[ \], done is \[x\]'; then ok "ledger: a done work package marked open fails"; else bad "ledger, the map with WP-07 open: exit $rc, $(fails) failed"; show; fi
good_map | awk '/\*\*WP-07\*\*/ { held = $0; next } { print } /\*\*WP-08\*\*/ { print held }' > "$tmp/moved.map"
ledger moved
if only 'headings: WP-07 under "Milestone 3: Share", not Milestone 2'; then ok "ledger: a task under the heading of another milestone fails"; else bad "ledger, the map with a moved task: exit $rc, $(fails) failed"; show; fi

# 10. The header line, the first line of the section, the order of the sections and the date.
good_map | sed 's/^- Plan: none$/- Plan: PLAN.md/' > "$tmp/named.map"
ledger named
if only 'the Plan: line of the map is not none'; then ok "ledger: a map that names the ledger as a plan file fails"; else bad "ledger, the map with Plan: PLAN.md: exit $rc, $(fails) failed"; show; fi
good_map | grep -v '^Transcribed from' > "$tmp/unsaid.map"
ledger unsaid
if only 'the Plan section does not start with Transcribed from PLAN.md'; then ok "ledger: a Plan section that does not say where it comes from fails"; else bad "ledger, the map without Transcribed from: exit $rc, $(fails) failed"; show; fi
good_map | awk '/^## .*Plan/ { hold = 1 } /^## .*Documented/ { hold = 0 } hold { held = held $0 "\n"; next } { print } END { printf "%s", held }' > "$tmp/last.map"
ledger last
if [ "$rc" -eq 1 ] && has 'the sections of the map'; then ok "ledger: a Plan section after the other sections fails"; else bad "ledger, the map with the Plan section last: exit $rc, $(fails) failed"; show; fi
good_map | sed 's/^- Updated: .*/- Updated: 2020-01-01/' > "$tmp/old.map"
ledger old
if only 'Updated: is not'; then ok "ledger: a map with another date fails"; else bad "ledger, the map with an old date: exit $rc, $(fails) failed"; show; fi

# 11. A wrong count in the root row of the reply fails on bar 1, and a run that left no map fails.
{ echo '```text'; tr -d '\r' < tests/expected/ledger.txt | sed 's|3/7 tasks done|4/7 tasks done|'; echo '```'; } > "$tmp/lcount.md"
ledger right lcount
if only 'bar 1: rows differ'; then ok "ledger: a wrong count in the reply fails"; else bad "ledger, the reply with a wrong count: exit $rc, $(fails) failed"; show; fi
ledger none
if [ "$rc" -eq 1 ] && has 'the run left no PROGRESS.md'; then ok "ledger: a run that left no map fails"; else bad "ledger, no map: exit $rc, $(fails) failed"; show; fi

# 12. A map file that does not exist, or a map for another case, is exit 2.
ledger nosuchfile
if [ "$rc" -eq 2 ] && grep -q '^cannot run: TRIAL_MAP names no file' "$tmp/out.txt"; then ok "a missing map file is exit 2"; else bad "missing map file: exit $rc"; show; fi
TRIAL_REPLY="$tmp/good.md" TRIAL_MAP="$tmp/right.map" bash tests/trials/run.sh show > "$tmp/out.txt" 2>&1; rc=$?
if [ "$rc" -eq 2 ] && grep -q '^cannot run: TRIAL_MAP goes with TRIAL_REPLY, for the ledger trial' "$tmp/out.txt"; then ok "a map for the show trial is exit 2"; else bad "TRIAL_MAP with show: exit $rc"; show; fi

# 13. None of this started an agent.
if [ ! -e "$tmp/agent-started" ]; then ok "no agent was started"; else bad "the claude command was called $(grep -c . "$tmp/agent-started") time(s)"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
