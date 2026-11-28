#!/usr/bin/env bash
# FIX-021: the three shell examples of the skill ("Counting with a shell"), taken out of SKILL.md
# and run as they stand: on the sample project, where their numbers must give the rows of the
# reference (tests/expected/sample.txt), and on a plan, a changelog and a map written here to hold
# what a plain reading gets wrong: fences of tildes and backticks, tabs, other bullets, a capital X,
# a cancelled task with tasks under it, an entry whose Includes lists parents, has prose after it
# or stands on a second line, a Plan section in the map.
cd "$(dirname "$0")/.." || exit 2
pass=0; failed=0
ok() { pass=$((pass + 1)); echo "ok   $1"; }
bad() { failed=$((failed + 1)); echo "FAIL $1"; }
tmp="$(mktemp -d)" || exit 2
trap 'rm -rf "$tmp"' EXIT
SKILL=plugin/skills/progress/SKILL.md
REF=tests/expected/sample.txt

# The examples are the bash block under their heading, and nothing else of the skill.
tr -d '\r' < "$SKILL" | awk '
  /^### Counting with a shell/ { on = 1; next }
  on && !inb && /^#/ { exit }
  on && /^```bash$/ { inb = 1; next }
  inb && /^```$/ { exit }
  inb { print }' > "$tmp/examples.sh"
cmds="$(grep -c "^awk '" "$tmp/examples.sh")"
files="$(grep -oE "' [A-Z]+\.md\$" "$tmp/examples.sh" | tr -d "' " | tr '\n' ' ')"
if [ "$cmds" -eq 3 ] && [ "$files" = "TODO.md CHANGELOG.md PROGRESS.md " ]; then ok "the skill holds three examples: for the plan, the changelog and the map"
else bad "the block under 'Counting with a shell' holds $cmds awk commands, for: $files"; fi
if [ -s "$tmp/examples.sh" ] && bash -n "$tmp/examples.sh" 2> "$tmp/syntax.txt"; then ok "the examples parse as shell"; else bad "the examples do not parse: $(head -n 1 "$tmp/syntax.txt")"; fi

# run <folder>   Runs the examples in that folder: the first line of what they print is the plan,
# the second the changelog, the rest the map, sorted (awk gives its lines in no fixed order).
run() {
  (cd "$1" && bash "$tmp/examples.sh") > "$tmp/out.txt" 2> "$tmp/err.txt"; rc=$?
  tr -d '\r' < "$tmp/out.txt" > "$tmp/out.lf"
  plan="$(sed -n '1p' "$tmp/out.lf")"
  log="$(sed -n '2p' "$tmp/out.lf")"
  sed -n '3,$p' "$tmp/out.lf" | LC_ALL=C sort > "$tmp/map.txt"
}
# num <text> <pattern with one group>   The number the group holds, or nothing.
num() { printf '%s\n' "$1" | sed -n -E "s/$2/\\1/p"; }
# ref <start of a row>   That row of the reference.
ref() { tr -d '\r' < "$REF" | grep -m 1 "^$1"; }
# weight <section [marker]>   The weight the map example printed for it, 0 when it printed none.
weight() { w="$(grep -F "$1:" "$tmp/map.txt" | sed -E 's/.* weight ([0-9]+)$/\1/')"; echo "${w:-0}"; }
# items <section>   The items of that section in the map, without the dropped ones.
items() { grep "^$1 " "$tmp/map.txt" | grep -v -F '[-]' | sed -E 's/.*: ([0-9]+) items.*/\1/' | awk '{ n += $1 } END { print n + 0 }'; }
# shares <weight>...   The percentages of a bar by the rule of the skill: every share rounded down,
# the points still missing to the largest remainders, the earlier stage on a tie.
shares() {
  awk -v list="$*" 'BEGIN {
    n = split(list, w, " "); for (i = 1; i <= n; i++) tot += w[i]
    for (i = 1; i <= n; i++) { p[i] = int(w[i] * 100 / tot); r[i] = (w[i] * 100) % tot; sum += p[i] }
    while (sum < 100) { best = 0; for (i = 1; i <= n; i++) if (!used[i] && (!best || r[i] > r[best])) best = i; p[best]++; used[best] = 1; sum++ }
    for (i = 1; i <= n; i++) printf "%d ", p[i]; print "" }'
}
percents() { printf '%s\n' "$1" | grep -oE '[0-9]+%' | tr -d '%' | tr '\n' ' '; echo; }

# 1. The sample project.
run tests/fixtures/sample
if [ "$rc" -eq 0 ] && [ ! -s "$tmp/err.txt" ]; then ok "the examples run on the sample project without an error"; else bad "the examples on the sample project: exit $rc, $(head -n 1 "$tmp/err.txt")"; fi
if [ "$plan" = "1 of 5 leaf tasks done, 1 active, 1 blocked" ]; then ok "sample: the plan has 5 leaf tasks, 1 done, 1 active, 1 blocked"; else bad "sample, the plan: $plan"; fi
if [ "$log" = "5 tasks in 3 unreleased entries" ]; then ok "sample: the changelog has 5 tasks in 3 unreleased entries (one entry lists 3 with Includes)"; else bad "sample, the changelog: $log"; fi
# Plan and changelog together are the root row of bar 1 in the reference, and the changelog alone
# its row "shipped (unreleased)".
root="$(ref '1 PLAN ')"
want="$(num "$root" '.* ([0-9]+)\/[0-9]+ tasks done .*') $(num "$root" '.* [0-9]+\/([0-9]+) tasks done .*') $(num "$root" '.* ([0-9]+) active.*') $(num "$root" '.* ([0-9]+) blocked.*')"
d="$(num "$plan" '^([0-9]+) of .*')"; a="$(num "$plan" '^[0-9]+ of ([0-9]+) .*')"; s="$(num "$log" '^([0-9]+) tasks .*')"
got="$((${d:-0} + ${s:-0})) $((${a:-0} + ${s:-0})) $(num "$plan" '.* ([0-9]+) active.*') $(num "$plan" '.* ([0-9]+) blocked.*')"
if [ "$want" = "6 10 1 1" ] && [ "$got" = "$want" ]; then ok "sample: plan and changelog add up to the root row of bar 1 in the reference (6/10, 1 active, 1 blocked)"
else bad "sample: the examples give [$got], the reference row of bar 1 [$want]"; fi
shipped="$(num "$(ref '  shipped (unreleased) ')" '.* ([0-9]+)\/[0-9]+$')"
if [ -n "$shipped" ] && [ "$s" = "$shipped" ]; then ok "sample: the tasks of the changelog are the row shipped (unreleased) of the reference ($shipped)"; else bad "sample: the changelog example gives [$s] tasks, the reference row shipped (unreleased) [$shipped]"; fi
# The map: its items are the items of bars 2 and 3, and its weights give their percentages.
docs="$(items documented)"; all="$((docs + $(items prospects)))"
want2="$(num "$(ref '2 DOCS ')" '.* ([0-9]+) items$') $(num "$(ref '3 POTENTIAL ')" '.* ([0-9]+) items$')"
if [ "$want2" = "10 14" ] && [ "$docs $all" = "$want2" ]; then ok "sample: the items of the map are the 10 and 14 items of bars 2 and 3 in the reference"
else bad "sample: the examples give [$docs $all] items, the reference rows [$want2]"; fi
b="$(weight 'documented [x]')"; p="$(weight 'documented [>]')"; n="$(weight 'documented [ ]')"
pb="$(weight 'prospects [x]')"; pp="$(weight 'prospects [>]')"; pq="$(weight 'prospects [?]')"
got2="$(shares "$b" "$p" "$n")"; got3="$(shares "$((b + pb))" "$((p + pp))" "$n" "$pq")"
if [ "$got2" = "$(percents "$(ref '2 DOCS ')")" ] && [ "$got3" = "$(percents "$(ref '3 POTENTIAL ')")" ] && [ "$got2" = "26 37 37 " ]; then ok "sample: the weights of the map give the percentages of bars 2 and 3 in the reference (26 37 37, 20 24 23 33)"
else bad "sample: the weights give [$got2] and [$got3], the reference rows [$(percents "$(ref '2 DOCS ')")] and [$(percents "$(ref '3 POTENTIAL ')")]"; fi
if [ "$(weight 'prospects [-]')" = 3 ] && [ "$(weight 'documented [-]')" = 0 ]; then ok "sample: the dropped prospect is listed under its own marker"; else bad "sample: the dropped items: $(grep -F '[-]' "$tmp/map.txt" | tr '\n' ';')"; fi

# 2. Files written to hold what a plain reading gets wrong.
edge="$tmp/edge"; mkdir "$edge"
T="$(printf '\t')"
{
  printf '%s\n' '# Plan' '' '~~~' '- [ ] a task in a fence of tildes' '~~~' '' '```' '- [x] a task in a fence of backticks' '```' ''
  printf '%s\n' '- [ ] a parent, not counted' "$T- [X] its child, done with a capital X after a tab" "$T- [/] its child, active"
  printf '%s\n' '  ```text' '  - [x] a task in a fence that is indented' '  ```'
  printf '%s\n' '* [!] a blocked task with a star' '+ [-] a cancelled task with a plus' '  - [x] under the cancelled task' '  - [ ] under the cancelled task too'
  printf '%s\n' '- [ ] a parent after the cancelled task, not counted' '  - [/] its child, active: the cancelled task above does not hide it' '- [ ] an open task' '- [-] a cancelled leaf'
} > "$edge/TODO.md"
{
  printf '%s\n' '# Changelog' '' '## [Unreleased]' '' '### Added' ''
  printf '%s\n' '- **A-1** (feat): a parent in the list. Includes: A-1.1, A-1.1.1, A-1.1.2, A-1.2. Validated: `make test`. Docs: A-9.1, A-9.2'
  printf '%s\n' '* **A-2** (fix): an entry with a star' '  and a second line'
  printf '%s\n' '+ **A-3** (task): a plus, and the parent listed last. Includes: A-3.1.1, A-3.1.'
  printf '%s\n' '- **A-4** (feat): the list on the lines after the first.' '  Includes: A-4.1, A-4.2,' '  A-4.3.'
  printf '%s\n' '- **A-5** (feat): prose after the word. Includes: a CSV writer and a PDF writer.'
  printf '%s\n' '- **A-6** (fix): the word twice. Includes: support for tabs. Includes: A-6.1, A-6.2. Fixed the order too.'
  printf '%s\n' '- **A-7** (task): marks, a word between, an ID twice, an ID that only looks like a parent. **Includes:** `A-7.1` and A-7.1, A-7.2; B-1, AB-1.2'
  printf '%s\n' '- **A-8** (task): no blank after the word. Includes:A-8.1,A-8.2'
  printf '%s\n' '' '~~~' '- an entry in a fence of tildes' '~~~' '' '```' '- an entry in a fence of backticks. Includes: X-1, X-2, X-3' '```' ''
  printf '%s\n' '## [1.0.0] - 2026-01-01' '' '- **OLD-1** (feat): released. Includes: OLD-1.1, OLD-1.2, OLD-1.3'
} > "$edge/CHANGELOG.md"
{
  printf '%s\n' '# Progress Map' '' '- Plan: none' '' '## 🗺️ Plan' '' 'Transcribed from plan.yml' '' '- [x] **WP-1** · S · a task of the plan, not an item of the map' ''
  printf '%s\n' '## 📚 Documented' '' '- [x] **DOC-001** · S · before the first area' '- [x] a checkbox without an ID in bold, not an item' '' '### Area' ''
  printf '%s\n' '- [x] **DOC-002** · XL · the largest size' '  - Source: README.md · Evidence: src/a.js' '- [>] **DOC-003** · L · planned' '- [ ] **DOC-004** · no size, so it weighs as M' '- [-] **DOC-005** · M · dropped'
  printf '%s\n' '' '~~~markdown' '- [x] **DOC-099** · XL · an item in a fence of tildes' '~~~' '' '```markdown' '- [>] **DOC-098** · XL · an item in a fence of backticks' '```'
  printf '%s\n' '' '## 🔭 Prospects' '' '- [?] **IDEA-001** · M · a prospect' '- [x] **IDEA-002** · S · a prospect that is built'
} > "$edge/PROGRESS.md"
run "$edge"
if [ "$rc" -eq 0 ] && [ ! -s "$tmp/err.txt" ]; then ok "the examples run on the written files without an error"; else bad "the examples on the written files: exit $rc, $(head -n 1 "$tmp/err.txt")"; fi
# Counted: the two children of the first parent, the blocked task, the child of the second parent
# and the open task. Not counted: the tasks in the three fences, the two parents, both cancelled
# tasks and the two under the first of them.
if [ "$plan" = "1 of 5 leaf tasks done, 2 active, 1 blocked" ]; then ok "plan: fences, parents and cancelled tasks with what is under them are not counted; tabs, other bullets and a capital X are"; else bad "the written plan: $plan"; fi
# A-1: 3 leaf IDs (A-1.1 is a parent, and the IDs after Docs: are not of the list). A-2: 1.
# A-3: 1 (A-3.1 is the parent of the other). A-4: 3, on two more lines. A-5: 1, no ID follows the
# word. A-6: 2, after the second Includes. A-7: 4 (A-7.1 once, A-7.2, B-1 and AB-1.2, which B-1
# does not start). A-8: 2. The fences and the released section are not counted.
if [ "$log" = "17 tasks in 8 unreleased entries" ]; then ok "changelog: an entry counts as the leaf IDs after its Includes, whatever stands around the list; fences and the released section are not counted"; else bad "the written changelog: $log (expected 17 tasks in 8 unreleased entries)"; fi
printf '%s\n' 'documented [ ]: 1 items, weight 2' 'documented [-]: 1 items, weight 2' 'documented [>]: 1 items, weight 3' 'documented [x]: 2 items, weight 6' \
  'prospects [?]: 1 items, weight 2' 'prospects [x]: 1 items, weight 1' > "$tmp/want.txt"
if cmp -s "$tmp/want.txt" "$tmp/map.txt"; then ok "map: the Plan section, fences and a checkbox without an ID are not counted, an item without a size weighs 2 and XL weighs 5"; else bad "the written map (expected <, got >):"; diff "$tmp/want.txt" "$tmp/map.txt" | grep '^[<>]'; fi

# 3. The same changelog with the line ends of Windows, one with nothing unreleased, and one whose
#    heading has no brackets.
mkdir "$tmp/crlf" "$tmp/none" "$tmp/bare"
for d in crlf none bare; do cp "$edge/TODO.md" "$edge/PROGRESS.md" "$tmp/$d/"; done
awk '{ printf "%s\r\n", $0 }' "$edge/CHANGELOG.md" > "$tmp/crlf/CHANGELOG.md"
run "$tmp/crlf"
if [ "$log" = "17 tasks in 8 unreleased entries" ]; then ok "changelog: line ends of Windows change nothing"; else bad "the changelog with CRLF line ends: $log"; fi
printf '%s\n' '# Changelog' '' '## [1.0.0]' '' '- **OLD-1** (feat): released' > "$tmp/none/CHANGELOG.md"
run "$tmp/none"
if [ "$log" = "0 tasks in 0 unreleased entries" ]; then ok "changelog: with no Unreleased section nothing is counted"; else bad "the changelog without an Unreleased section: $log"; fi
printf '%s\n' '# Changelog' '' '## Unreleased' '' '- one' '- two. Includes: B-1, B-2, B-3' '' '## 1.0.0' '' '- old' > "$tmp/bare/CHANGELOG.md"
run "$tmp/bare"
if [ "$log" = "4 tasks in 2 unreleased entries" ]; then ok "changelog: a heading without brackets is read the same"; else bad "the changelog with a bare heading: $log"; fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
